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

  listenOptions = description: port: {
    enable = lib.mkEnableOption description;
    host = mkOption {
      type = types.str;
      default = "127.0.0.1";
      description = "Address on which to listen.";
    };
    port = mkOption {
      type = types.port;
      default = port;
      description = "TCP port on which to listen.";
    };
    openFirewall = lib.mkEnableOption "opening the listening port in the firewall";
    extraArgs = mkOption {
      type = types.listOf types.str;
      default = [ ];
      description = "Additional command-line arguments, one list element per argument.";
    };
    environmentFile = mkOption {
      type = types.nullOr types.externalPath;
      default = null;
      description = "Optional runtime environment file for this systemd unit.";
    };
  };
  commands = {
    api = [
      "api-server"
      "--host"
      cfg.api.host
      "--port"
      (toString cfg.api.port)
    ]
    ++ lib.optionals (cfg.api.tier != null) [
      "--tier"
      cfg.api.tier
    ];
    webui = [
      "webui"
      "--server-name"
      cfg.webui.host
      "--server-port"
      (toString cfg.webui.port)
      "--api-url"
      cfg.webui.apiUrl
    ];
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
  modelSettings = cfg.settings.model or { };
  prefetchSettings.model = modelSettings // {
    # Selection needs the remote VLM address, but never its inference credential.
    vlm = lib.filterAttrs (
      name: _:
      builtins.elem name [
        "engine"
        "server_url"
      ]
    ) (modelSettings.vlm or { });
  };
  mkService =
    name:
    let
      service = cfg.${name};
      modelWorker = name != "webui";
      offline = modelWorker && cfg.prefetch.enable;
      downloads = modelWorker && !cfg.prefetch.enable;
      credential = name == "api" && cfg.api.llmAidedApiKeyFile != null;
      settings = if name == "api" then cfg.settings else removeAttrs cfg.settings [ "llm_aided" ];
      environment = common.environment settings // {
        MINERU_HOME = cfg.homeDir;
      };
      args = [ (lib.getExe' cfg.package "mineru-kit") ] ++ commands.${name} ++ service.extraArgs;
    in
    lib.nameValuePair "mineru-${name}" {
      description = "MinerU ${name} service";
      wantedBy = [ "multi-user.target" ];
      after = [ "network.target" ] ++ lib.optional offline "mineru-prefetch.service";
      requires = lib.optional offline "mineru-prefetch.service";
      environment =
        lib.throwIf (environment ? MINERU_LLM_AIDED_API_KEY)
          "Use services.mineru.api.llmAidedApiKeyFile for the LLM post-processing key."
          (
            lib.mapAttrs (_: literal) environment
            // lib.optionalAttrs downloads downloadEnvironment
            // lib.optionalAttrs offline { MINERU_MODEL_SOURCE = "local"; }
          );
      script =
        lib.optionalString credential ''
          MINERU_LLM_AIDED_API_KEY=$(<"$CREDENTIALS_DIRECTORY/llm-api-key")
          if [[ -z "$MINERU_LLM_AIDED_API_KEY" ]]; then
            echo "The MinerU LLM post-processing credential is empty" >&2
            exit 1
          fi
          export MINERU_LLM_AIDED_API_KEY
        ''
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
        EnvironmentFile =
          lib.optionals downloads downloadFiles
          ++ lib.optional (service.environmentFile != null) (literal service.environmentFile);
        LoadCredential =
          lib.optionals downloads downloadCredential
          ++ lib.optional credential "llm-api-key:${literal cfg.api.llmAidedApiKeyFile}";
      };
    };
in
{
  options.services.mineru =
    common.options
    // models.options
    // {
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
      api = listenOptions "the MinerU V1 parsing API" 8000 // {
        tier = mkOption {
          type = types.nullOr (
            types.enum [
              "auto"
              "flash"
              "basic"
              "standard"
              "advanced"
            ]
          );
          default = null;
          description = "Maximum PDF/image parsing tier advertised by the API. Null omits --tier.";
        };
        llmAidedApiKeyFile = mkOption {
          type = types.nullOr types.externalPath;
          default = null;
          description = "Runtime file containing the API key for LLM-aided post-processing.";
        };
      };
      webui = listenOptions "the MinerU Gradio WebUI" 7860 // {
        apiUrl = mkOption {
          type = types.nonEmptyStr;
          default = "http://127.0.0.1:8000";
          description = "URL of the running MinerU V1 parsing API used by this WebUI.";
        };
      };
      vlm = listenOptions "the MinerU OpenAI-compatible VLM server" 30000 // {
        engine = mkOption {
          type = types.enum [
            "auto"
            "llama-cpp"
            "vllm"
            "lmdeploy"
          ];
          default = "auto";
          description = "VLM serving engine. Choose an engine available in the selected package.";
        };
      };
    };

  config = lib.mkIf (enabled != [ ] || cfg.prefetch.enable) {
    services.mineru.settings.model.base_dir = lib.mkDefault cfg.modelsDir;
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
              common.environment prefetchSettings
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
