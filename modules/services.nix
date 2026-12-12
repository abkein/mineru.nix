{ packages }:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) mkOption types;
  cfg = config.services.mineru;
  common = import ./common.nix { inherit lib pkgs packages; };
  models = import ./model-tools.nix { inherit cfg lib pkgs; };
  enabled = lib.filter (name: cfg.${name}.enable) (builtins.attrNames commands);
  # systemd expands specifiers even in Environment= values.
  literal = lib.replaceStrings [ "%" ] [ "%%" ];

  localUrl =
    service:
    let
      host =
        if service.host == "0.0.0.0" then
          "127.0.0.1"
        else if service.host == "::" then
          "::1"
        else
          service.host;
      authority = if lib.hasInfix ":" host then "[${host}]" else host;
    in
    "http://${authority}:${toString service.port}";
  serviceOptions = import ./service-options.nix { inherit lib cfg localUrl; };
  flags = lib.cli.toCommandLineGNU { };
  commands = {
    api = [
      "api-server"
    ]
    ++ flags {
      inherit (cfg.api)
        host
        port
        tier
        concurrency
        ;
      upload-dir = cfg.api.uploadDir;
      retention-seconds = cfg.api.retentionSeconds;
      task-timeout = cfg.api.taskTimeout;
      url-timeout = cfg.api.urlTimeout;
      allow-http-source = cfg.api.allowHttpSource;
      disable-image-analysis = cfg.api.disableImageAnalysis;
      preload-models = cfg.api.preloadModels;
      log-level = cfg.api.logLevel;
    };
    webui = [
      "webui"
    ]
    ++ flags {
      server-name = cfg.webui.host;
      server-port = cfg.webui.port;
      api-url = cfg.webui.apiUrl;
      output-dir = cfg.webui.outputDir;
      max-pages = cfg.webui.maxPages;
      inherit (cfg.webui) concurrency;
      no-enable-example = !cfg.webui.enableExample;
      no-enable-api = !cfg.webui.enableApi;
    };
    vlm =
      let
        lmdeploy = cfg.vlm.engine == "lmdeploy";
      in
      [
        "vlm-server"
        "--engine"
        cfg.vlm.engine
        "--"
        (if lmdeploy then "--server-name" else "--host")
        cfg.vlm.host
        (if lmdeploy then "--server-port" else "--port")
        (toString cfg.vlm.port)
      ];
  };
  serviceConfig = {
    User = cfg.user;
    Group = cfg.group;
    SupplementaryGroups = [ "render" ];
    WorkingDirectory = literal cfg.homeDir;
    UMask = "0077";
    PrivateTmp = true;
    NoNewPrivileges = true;
  };
  downloadEnvironment = lib.optionalAttrs (cfg.models.huggingFaceTokenFile != null) {
    HF_TOKEN_PATH = "%d/huggingface-token";
  };
  downloadCredential = lib.optional (
    cfg.models.huggingFaceTokenFile != null
  ) "huggingface-token:${literal cfg.models.huggingFaceTokenFile}";
  downloadFiles = lib.optional (cfg.models.environmentFile != null) (
    literal cfg.models.environmentFile
  );
  # Unset fields must not mask config.yaml or trigger automatic device selection.
  environment =
    settings: common.environment (lib.filterAttrsRecursive (_: value: value != null) settings);
  sharedEnvironment = environment { inherit (cfg.settings) log update_check; };
  modelEnvironment = environment {
    model = {
      inherit (cfg.settings.model) source small_backend onnx_device;
      base_dir = cfg.modelsDir;
    };
  };
  serviceEnvironment =
    name:
    sharedEnvironment
    // lib.optionalAttrs (name != "webui") modelEnvironment
    // environment cfg.${name}.settings
    // cfg.${name}.extraEnvironment
    // {
      MINERU_HOME = cfg.homeDir;
    };
  apiEnvironment = serviceEnvironment "api";
  # Only the parser's backend and endpoint affect the inferred API repositories.
  prefetchEnvironment =
    modelEnvironment
    // lib.optionalAttrs cfg.api.enable (
      lib.filterAttrs (
        key: _:
        builtins.elem key [
          "MINERU_MODEL_SMALL_BACKEND"
          "MINERU_MODEL_ONNX_DEVICE"
          "MINERU_MODEL_VLM_SERVER_URL"
        ]
      ) apiEnvironment
    );
  upstreams = {
    api = lib.optional (
      cfg.vlm.enable && apiEnvironment.MINERU_MODEL_VLM_SERVER_URL == localUrl cfg.vlm
    ) "mineru-vlm.service";
    webui = lib.optional (cfg.api.enable && cfg.webui.apiUrl == localUrl cfg.api) "mineru-api.service";
    vlm = [ ];
  };

  credentials = {
    api = {
      MINERU_API_KEY = cfg.api.apiKeyFile;
      MINERU_MODEL_VLM_API_KEY = cfg.api.vlmApiKeyFile;
      MINERU_LLM_AIDED_API_KEY = cfg.api.llmAidedApiKeyFile;
    };
    webui.MINERU_API_KEY = cfg.webui.apiKeyFile;
    vlm =
      if cfg.vlm.engine == "llama-cpp" then
        { LLAMA_API_KEY = cfg.vlm.apiKeyFile; }
      else if cfg.vlm.engine == "vllm" then
        { VLLM_API_KEY = cfg.vlm.apiKeyFile; }
      else
        lib.throwIf (
          cfg.vlm.apiKeyFile != null
        ) "services.mineru.vlm.apiKeyFile requires engine = llama-cpp or vllm." { };
  };
  exportCredential = key: _: ''
    value=$(<"$CREDENTIALS_DIRECTORY/${key}")
    if [[ ! "$value" =~ [^[:space:]] ]]; then
      echo "Empty MinerU credential: ${key}" >&2
      exit 1
    fi
    export ${key}="$value"
  '';
  mkService =
    name:
    let
      service = cfg.${name};
      modelWorker = name != "webui";
      offline = modelWorker && cfg.prefetch.enable;
      downloads = modelWorker && !cfg.prefetch.enable;
      secrets = lib.filterAttrs (_: path: path != null) credentials.${name};
      env = serviceEnvironment name;
      args = [ (lib.getExe' cfg.package "mineru-kit") ] ++ commands.${name} ++ service.extraArgs;
    in
    lib.nameValuePair "mineru-${name}" {
      description = "MinerU ${name} service";
      wantedBy = [ "multi-user.target" ];
      wants = upstreams.${name};
      after = [ "network.target" ] ++ upstreams.${name} ++ lib.optional offline "mineru-prefetch.service";
      requires = lib.optional offline "mineru-prefetch.service";
      environment =
        lib.throwIf (lib.intersectAttrs credentials.${name} env != { })
          "Use MinerU's runtime key file options instead of putting API keys in the Nix store."
          (
            lib.mapAttrs (_: literal) env
            // lib.optionalAttrs downloads downloadEnvironment
            // lib.optionalAttrs offline { MINERU_MODEL_SOURCE = "local"; }
          );
      script =
        lib.concatStrings (lib.mapAttrsToList exportCredential secrets)
        + lib.optionalString offline ''
          # EnvironmentFile has higher systemd precedence than Environment.
          export MINERU_MODEL_SOURCE=local
        ''
        + ''
          exec ${lib.escapeShellArgs args}
        '';
      serviceConfig = serviceConfig // {
        BindReadOnlyPaths = lib.optionals modelWorker models.binds;
        Restart = "on-failure";
        RestartSec = "10s";
        EnvironmentFile = lib.optionals downloads downloadFiles;
        LoadCredential =
          lib.optionals downloads downloadCredential
          ++ lib.mapAttrsToList (key: path: "${key}:${literal path}") secrets;
      };
    };
in
{
  imports =
    let
      path = name: lib.splitString "." "services.mineru.${name}";
      moved = name: lib.mkRenamedOptionModule (path "settings.${name}") (path "api.settings.${name}");
      vlmAlias =
        name: field: lib.mkAliasOptionModule (path "api.${name}") (path "api.settings.model.vlm.${field}");
    in
    [
      (lib.mkRenamedOptionModule (path "settings.model.base_dir") (path "modelsDir"))
      (moved "model.vlm")
      (moved "flash")
      (moved "llm_aided")
      (moved "render")
      (vlmAlias "vlmServerUrl" "server_url")
      (vlmAlias "vlmModel" "model")
      (vlmAlias "vlmHttpTimeout" "http_timeout")
      (vlmAlias "vlmMaxConcurrency" "max_concurrency")
    ];

  options.services.mineru = lib.recursiveUpdate serviceOptions models.options // {
    inherit (common.options) package;
    user = mkOption {
      type = types.str;
      default = "mineru";
      description = "Service user.";
    };
    group = mkOption {
      type = types.str;
      default = "mineru";
      description = "Service group.";
    };
    homeDir = mkOption {
      type = types.externalPath;
      default = "/var/lib/mineru";
      description = "Writable MinerU home and working directory for the services.";
    };
    modelsDir = mkOption {
      type = types.externalPath;
      default = "/var/cache/mineru";
      description = "Writable cache for models managed by MinerU.";
    };
  };

  config = lib.mkIf (enabled != [ ] || cfg.prefetch.enable) {
    users.groups.${cfg.group} = { };
    users.users.${cfg.user} = {
      isSystemUser = true;
      group = cfg.group;
      home = cfg.homeDir;
    };
    systemd.tmpfiles.settings.mineru =
      lib.genAttrs
        (map literal (
          [
            cfg.homeDir
            cfg.modelsDir
          ]
          ++ models.mountPoints
        ))
        (_: {
          d = {
            mode = ":0750";
            user = ":${cfg.user}";
            group = ":${cfg.group}";
          };
        });
    systemd.services =
      builtins.listToAttrs (map mkService enabled)
      // lib.optionalAttrs cfg.prefetch.enable {
        mineru-prefetch = {
          description = "Verify and prefetch MinerU models";
          wantedBy = [ "multi-user.target" ];
          wants = [ "network-online.target" ];
          after = [ "network-online.target" ];
          environment =
            lib.mapAttrs (_: literal) (
              prefetchEnvironment
              // cfg.prefetch.extraEnvironment
              // {
                MINERU_HOME = cfg.homeDir;
              }
            )
            // downloadEnvironment;
          serviceConfig = serviceConfig // {
            Type = "oneshot";
            EnvironmentFile = downloadFiles;
            LoadCredential = downloadCredential;
            BindReadOnlyPaths = models.binds;
          };
          script = models.prefetchScript;
        };
      };
    networking.firewall.allowedTCPPorts = map (name: cfg.${name}.port) (
      lib.filter (name: cfg.${name}.openFirewall) enabled
    );
  };
}
