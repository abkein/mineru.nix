{
  description = "Building and testing Mineru";

  inputs = {
    # essentially nixpkgs-ubstable
    nixpkgs.url = "github:NixOS/nixpkgs/a9fa3df918792cfe4c63b20626d8ce511b9328b5";

    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
  };

  outputs =
    {
      # self,
      flake-parts,
      # nixpkgs,
      ...
    }@inputs:
    flake-parts.lib.mkFlake { inherit inputs; } (
      let
        mineru-overlay = final: prev: {
          python3Packages = prev.python3Packages.overrideScope (
            pyFinal: pyPrev:
            let
              callPackage = pyFinal.callPackage;
            in
            {
              pypdfium2 = callPackage ./pypdfium2-pkg/default.nix { };
              pdftext = callPackage ./pdftext-pkg/pdftext.nix { };
              robust-downloader = callPackage ./robust-downloader-pkg/robust-downloader.nix { };
              fasttext-predict = callPackage ./fasttext-predict-pkg/fasttext-predict.nix { };
              fast-langdetect = callPackage ./fast-langdetect-pkg/fast-langdetect.nix { };
              qwen-vl-utils = callPackage ./qwen-vl-utils-pkg/qwen-vl-utils.nix { };
              decord = callPackage ./decord-pkg/decord-py.nix { };
              mineru-vl-utils = callPackage ./mineru-vl-utils-pkg/mineru-vl-utils.nix {
                accelerate = pyFinal.accelerate_0;
              };
              mistral-common = callPackage ./mistral-common-pkg/mistral-common.nix { };
              mlx = callPackage ./mlx-pkg/mlx.nix { };
              mlx-vlm = callPackage ./mlx-vlm-pkg/mlx-vlm.nix { };
              gradio-client = callPackage ./gradio-pkg/client.nix { };
              gradio = callPackage ./gradio-pkg/gradio.nix { };
              anthropic = callPackage ./anthropic-pkg { };
              llguidance = callPackage ./llguidance-pkg { };
              tokenizers_0 = pyPrev.tokenizers.override { huggingface-hub = pyPrev.huggingface-hub_0; };
              accelerate_0 = pyPrev.accelerate.override { huggingface-hub = pyPrev.huggingface-hub_0; };
              transformers_4 =
                (pyPrev.transformers_4.override {
                  huggingface-hub = pyPrev.huggingface-hub_0;
                  tokenizers = pyFinal.tokenizers_0;
                }).overridePythonAttrs
                  (_: {
                    catchConflicts = false;
                  });
              vllm = callPackage ./vllm-pkg/vllm.nix { tokenizers = pyFinal.tokenizers_0; };
              opentelemetry-semantic-conventions-ai =
                callPackage ./opentelemetry-semantic-conventions-ai-pkg/opentelemetry-semantic-conventions-ai.nix
                  { };
              mineru = callPackage ./mineru-pkg/mineru.nix { accelerate = pyFinal.accelerate_0; };
            }
          );

          oneDNN = final.callPackage ./onednn-pkg { };
          decord-cpp = final.callPackage ./decord-pkg/decord-cpp.nix { };
        };
      in
      {
        systems = [
          "aarch64-darwin"
          "aarch64-linux"
          "x86_64-linux"
        ];

        perSystem =
          {
            self',
            # config,
            inputs',
            lib,
            pkgs,
            system,
            ...
          }:
          {
            _module.args.pkgs = import inputs.nixpkgs {
              inherit system;
              overlays = [ mineru-overlay ];
              config = {
                allowUnfree = true;
                rocmSupport = true;
                problems.handlers = {
                  transformers.broken = "warn";
                };
              };
            };

            packages = with pkgs.python3Packages; {
              default = mineru;
              mineru = mineru;
              mineru-all = pkgs.symlinkJoin {
                name = "mineru-all";
                paths = [ mineru ] ++ mineru.optional-dependencies.all;
              };
              # pdftext = pdftext;
              # robust-downloader = robust-downloader;
              # fasttext-predict = fasttext-predict;
              # fast-langdetect = fast-langdetect;
              # qwen-vl-utils = qwen-vl-utils;
              # decord-cpp = pkgs.decord-cpp;
              # decord = decord;
              # mineru-vl-utils = mineru-vl-utils;
              # mlx = mlx;
              # mlx-vlm = mlx-vlm;
              # gradio = gradio;
              # gradio-client = gradio-client;
              # anthropic = anthropic;
              # llguidance = llguidance;
              # vllm = vllm;
              # mistral-common = mistral-common;
              # opentelemetry-semantic-conventions-ai = opentelemetry-semantic-conventions-ai;
              # oneDNN = pkgs.oneDNN;
            };

            checks = {
              packages = lib.mapAttrs' (n: lib.nameValuePair "package-${n}") self'.packages;
            };

            devShells.default = pkgs.mkShell {
              packages = with pkgs.python3Packages; [ mineru ] ++ mineru.optional-dependencies.all;
              env = {
                MINERU_MODEL_SOURCE = "local";
                MINERU_TOOLS_CONFIG_JSON = "/home/kein/repos/mineru/mineru.json";
                MINERU_FORMULA_ENABLE = "true";
                MINERU_FORMULA_CH_SUPPORT = "true";
                MINERU_TABLE_ENABLE = "true";
                MINERU_TABLE_MERGE_ENABLE = "true";
                MINERU_API_ENABLE_FASTAPI_DOCS = "true";
                MINERU_API_OUTPUT_ROOT = "/home/kein/repos/mineru/pdfextracts";
                MINERU_INTRA_OP_NUM_THREADS = "8";
                MINERU_INTER_OP_NUM_THREADS = "1";
                MINERU_API_MAX_CONCURRENT_REQUESTS = "1";
              };
              # shellHook = ''
              #   # export VLLM_CPU_KVCACHE_SPACE=40
              #   # export VLLM_CPU_NUM_OF_RESERVED_CPU=2
              # '';
            };

            apps = with pkgs.python3Packages; {
              mineru = {
                type = "app";
                program = "${mineru}/bin/mineru";
              };
            };
          };
      }
    );
}
