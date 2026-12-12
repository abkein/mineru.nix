{
  lib,
  cfg,
  localUrl,
}:
let
  inherit (lib) mkOption types;
  optional =
    type: description:
    mkOption {
      type = types.nullOr type;
      default = null;
      inherit description;
    };
  logLevel = types.enum [
    "trace"
    "debug"
    "info"
    "warning"
    "error"
    "critical"
  ];
  endpoint = types.strMatching "https?://[^[:space:]]+";
  source = types.enum [
    "auto"
    "huggingface"
    "modelscope"
    "local"
  ];
  engine = types.enum [
    "auto"
    "llama-cpp"
    "vllm"
    "lmdeploy"
  ];
  shared = {
    log.level = optional logLevel "Global MinerU log level, including the Loguru sink.";
    update_check = {
      enabled = optional (types.either types.bool (
        types.enum [ "auto" ]
      )) "Whether to check for MinerU updates.";
      source = optional (types.enum [
        "auto"
        "pypi"
        "tuna"
      ]) "Package index for the update check.";
    };
  };
  # llama.cpp also uses the small-model backend to choose a device.
  model = {
    source = optional source "Model provider for direct downloads. Prefetch uses the shared source.";
    small_backend = optional (types.enum [
      "auto"
      "onnx"
      "torch"
    ]) "Backend for small models and automatic device selection.";
    onnx_device = optional (types.enum [
      "auto"
      "cpu"
      "gpu"
    ]) "ONNX inference device.";
  };
  delimiters = {
    left = optional types.nonEmptyStr "Opening LaTeX delimiter.";
    right = optional types.nonEmptyStr "Closing LaTeX delimiter.";
  };
  extraEnvironment = mkOption {
    type = types.attrsOf types.str;
    default = { };
    example = {
      OMP_NUM_THREADS = "4";
    };
    description = "Additional environment variables for this unit only. Values are public in the Nix store.";
  };
  listen = description: port: {
    enable = lib.mkEnableOption description;
    host = mkOption {
      type = types.nonEmptyStr;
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
      description = "Additional command-line arguments. VLM arguments go to the selected engine.";
    };
    inherit extraEnvironment;
  };

in
{
  prefetch = { inherit extraEnvironment; };
  # Shared defaults and the model cache belong to the whole deployment.
  settings = shared // {
    inherit model;
  };
  api = listen "the MinerU V1 parsing API" 8000 // {
    uploadDir = optional types.nonEmptyStr "Upload directory. By default the API creates a temporary directory.";
    tier = optional (types.enum [
      "auto"
      "flash"
      "basic"
      "standard"
      "advanced"
    ]) "Maximum PDF/image parsing tier advertised by the API. Null omits --tier.";
    retentionSeconds = optional types.ints.unsigned "Seconds to keep completed tasks (default 86400). Zero disables collection.";
    concurrency = optional types.ints.positive "Maximum concurrent parse jobs (default 1).";
    taskTimeout = optional types.ints.positive "Maximum execution time per file in seconds (default 3600).";
    urlTimeout = optional types.ints.positive "Download timeout for URL sources in seconds (default 60).";
    allowHttpSource = lib.mkEnableOption "plain HTTP for URL sources";
    disableImageAnalysis = mkOption {
      type = types.bool;
      default = false;
      description = "Disable image analysis for Hybrid parsing.";
    };
    preloadModels = lib.mkEnableOption "initializing the VLM client and Hybrid models at startup";
    logLevel = optional logLevel "API server log level (--log-level). Defaults to the global MinerU level.";
    apiKeyFile = optional types.externalPath "File containing the bearer key required from parsing API clients.";
    vlmApiKeyFile = optional types.externalPath "File containing the bearer key for the VLM endpoint.";
    llmAidedApiKeyFile = optional types.externalPath "File containing the API key for LLM-aided post-processing.";
    settings = shared // {
      model = model // {
        vlm = {
          server_url = mkOption {
            type = endpoint;
            default = localUrl cfg.vlm;
            defaultText = lib.literalExpression ''"http://<VLM host>:<VLM port>"'';
            description = "OpenAI-compatible VLM endpoint. Wildcard binds use loopback.";
          };
          model = optional types.str "VLM model identifier. An empty string enables discovery.";
          http_timeout = optional types.ints.positive "VLM HTTP timeout in seconds (default 600).";
          max_concurrency = optional types.ints.positive "Maximum concurrent VLM requests (default 100).";
        };
      };
      flash.layout_confidence_threshold = optional (types.numbers.between 0 1) "Minimum Flash layout confidence (default 0.90).";
      render.latex_delimiters = {
        display = delimiters;
        inline = delimiters;
      };
      llm_aided = {
        base_url = optional types.nonEmptyStr "OpenAI-compatible endpoint for LLM post-processing.";
        model = optional types.nonEmptyStr "LLM post-processing model name.";
        enable_thinking = optional types.bool "Whether to request thinking from the post-processing model.";
        max_concurrency = optional types.ints.positive "Maximum concurrent post-processing requests (default 16).";
        allow_partial_title_leveling = optional types.bool "Allow partial results from title leveling.";
        features = {
          title_leveling = optional types.bool "Infer heading levels using the LLM.";
          cross_page_table_cell_merge = optional types.bool "Merge table cells across pages using the LLM.";
        };
      };
    };
  };
  webui = listen "the MinerU Gradio WebUI" 7860 // {
    settings = shared;
    apiUrl = mkOption {
      type = endpoint;
      default = localUrl cfg.api;
      defaultText = lib.literalExpression ''"http://<API host>:<API port>"'';
      description = "MinerU V1 parsing API used by this WebUI. Wildcard binds use loopback.";
    };
    apiKeyFile = optional types.externalPath "File containing the bearer key sent to the parsing API.";
    outputDir = optional types.nonEmptyStr "WebUI artifact directory (default ./output).";
    maxPages = optional types.ints.positive "Maximum pages per PDF or paginated image. Null leaves the page count unlimited.";
    concurrency = optional types.ints.positive "Maximum concurrent WebUI conversions. By default there is no local limit.";
    enableExample = mkOption {
      type = types.bool;
      default = true;
      description = "Show local examples in the WebUI.";
    };
    enableApi = mkOption {
      type = types.bool;
      default = true;
      description = "Expose the Gradio event API.";
    };
  };
  vlm = listen "the MinerU OpenAI-compatible VLM server" 30000 // {
    settings = shared // {
      inherit model;
    };
    apiKeyFile = optional types.externalPath "File containing the bearer key required by the VLM server. Set engine explicitly to llama-cpp or vllm.";
    engine = mkOption {
      type = engine;
      default = "auto";
      description = "VLM serving engine. Choose an engine available in the selected package.";
    };
  };
}
