{
  lib,
  pkgs,
  module,
}:
let
  evaluate =
    mineru:
    (lib.nixosSystem {
      system = pkgs.stdenv.hostPlatform.system;
      modules = [
        module
        {
          system.stateVersion = "26.11";
          services = { inherit mineru; };
        }
      ];
    }).config.systemd;

  local = evaluate {
    settings.model = {
      source = "huggingface";
      onnx_device = "cpu";
    };
    prefetch.enable = true;
    api = {
      enable = true;
      host = "0.0.0.0";
      port = 8100;
      retentionSeconds = 0;
      preloadModels = true;
      apiKeyFile = "/run/keys/api";
      vlmHttpTimeout = 20;
      settings = {
        model.small_backend = "onnx";
        llm_aided.enable_thinking = false;
        render.latex_delimiters.inline.left = "\\(";
      };
      extraEnvironment.EXAMPLE = "100%";
    };
    webui = {
      enable = true;
      enableExample = false;
      maxPages = 5;
    };
    vlm = {
      enable = true;
      host = "::";
      port = 31000;
    };
  };
  inherit (local.services)
    mineru-api
    mineru-webui
    mineru-vlm
    mineru-prefetch
    ;
  remote =
    (evaluate {
      api = {
        enable = true;
        vlmServerUrl = "https://vlm.example.org/v1";
      };
      webui = {
        enable = true;
        apiUrl = "https://api.example.org";
      };
      vlm.enable = true;
    }).services;
  standalone = (evaluate { api.enable = true; }).services;
in
assert mineru-api.environment.MINERU_MODEL_VLM_SERVER_URL == "http://[::1]:31000";
assert mineru-api.environment.MINERU_MODEL_VLM_HTTP_TIMEOUT == "20";
assert mineru-api.environment.MINERU_LLM_AIDED_ENABLE_THINKING == "false";
assert mineru-api.environment.MINERU_RENDER_LATEX_DELIMITERS_INLINE_LEFT == "\\(";
assert mineru-api.environment.EXAMPLE == "100%%";
assert mineru-api.environment.MINERU_MODEL_SOURCE == "local";
assert mineru-api.serviceConfig.LoadCredential == [ "MINERU_API_KEY:/run/keys/api" ];
assert lib.hasInfix "--retention-seconds=0" mineru-api.script;
assert lib.hasInfix "--preload-models" mineru-api.script;
assert lib.elem "mineru-vlm.service" mineru-api.after;
assert lib.hasInfix "--api-url=http://127.0.0.1:8100" mineru-webui.script;
assert lib.hasInfix "--no-enable-example" mineru-webui.script;
assert lib.hasInfix "--max-pages=5" mineru-webui.script;
assert lib.elem "mineru-api.service" mineru-webui.after;
assert !(mineru-webui.environment ? MINERU_MODEL_BASE_DIR);
assert !(mineru-vlm.environment ? MINERU_MODEL_VLM_SERVER_URL);
assert mineru-prefetch.environment.MINERU_MODEL_SOURCE == "huggingface";
assert mineru-prefetch.environment.MINERU_MODEL_SMALL_BACKEND == "onnx";
assert
  mineru-prefetch.environment.MINERU_MODEL_VLM_SERVER_URL
  == mineru-api.environment.MINERU_MODEL_VLM_SERVER_URL;
assert lib.all
  (unit: !(unit.environment ? EXAMPLE || unit.environment ? MINERU_LLM_AIDED_ENABLE_THINKING))
  [
    mineru-webui
    mineru-vlm
    mineru-prefetch
  ];
assert remote.mineru-api.environment.MINERU_MODEL_VLM_SERVER_URL == "https://vlm.example.org/v1";
assert lib.hasInfix "https://api.example.org" remote.mineru-webui.script;
assert remote.mineru-api.wants == [ ] && remote.mineru-webui.wants == [ ];
assert standalone.mineru-api.environment.MINERU_MODEL_VLM_SERVER_URL == "http://127.0.0.1:30000";
assert !(standalone ? mineru-vlm) && standalone.mineru-api.wants == [ ];
pkgs.symlinkJoin {
  name = "mineru-service-units";
  paths = map (name: local.units."mineru-${name}.service".unit) [
    "api"
    "webui"
    "vlm"
    "prefetch"
  ];
}
