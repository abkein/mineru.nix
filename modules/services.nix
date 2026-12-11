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
  mkService =
    name:
    let
      service = cfg.${name};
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
      after = [ "network.target" ];
      environment =
        lib.throwIf (environment ? MINERU_LLM_AIDED_API_KEY)
          "Use services.mineru.api.llmAidedApiKeyFile for the LLM post-processing key."
          (lib.mapAttrs (_: literal) environment);
      script =
        lib.optionalString credential ''
          MINERU_LLM_AIDED_API_KEY=$(<"$CREDENTIALS_DIRECTORY/llm-api-key")
          if [[ -z "$MINERU_LLM_AIDED_API_KEY" ]]; then
            echo "The MinerU LLM post-processing credential is empty" >&2
            exit 1
          fi
          export MINERU_LLM_AIDED_API_KEY
        ''
        + ''
          exec ${lib.escapeShellArgs args}
        '';
      serviceConfig = {
        User = "mineru";
        Group = "mineru";
        SupplementaryGroups = [ "render" ];
        WorkingDirectory = literal cfg.homeDir;
        UMask = "0077";
        PrivateTmp = true;
        NoNewPrivileges = true;
        Restart = "on-failure";
        RestartSec = "10s";
        EnvironmentFile = lib.optional (service.environmentFile != null) (literal service.environmentFile);
        LoadCredential = lib.optional credential "llm-api-key:${literal cfg.api.llmAidedApiKeyFile}";
      };
    };
in
{
  options.services.mineru = common.options // {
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
        type = types.enum [
          "auto"
          "flash"
          "basic"
          "standard"
          "advanced"
        ];
        default = "auto";
        description = "Maximum PDF/image parsing tier advertised by the API.";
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

  config = lib.mkIf (enabled != [ ]) {
    services.mineru.settings.model.base_dir = lib.mkDefault cfg.modelsDir;
    users.groups.mineru = { };
    users.users.mineru = {
      isSystemUser = true;
      group = "mineru";
      home = cfg.homeDir;
    };
    systemd.tmpfiles.settings.mineru =
      lib.genAttrs
        (map literal [
          cfg.homeDir
          cfg.modelsDir
        ])
        (_: {
          d = {
            mode = ":0750";
            user = ":mineru";
            group = ":mineru";
          };
        });
    systemd.services = builtins.listToAttrs (map mkService enabled);
    networking.firewall.allowedTCPPorts = map (name: cfg.${name}.port) (
      lib.filter (name: cfg.${name}.openFirewall) enabled
    );
  };
}
