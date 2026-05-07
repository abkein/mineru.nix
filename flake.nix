{
  description = "Unified flake";

  inputs = {
    system-flake.url = "path:/home/kein/nixos-configuration";
    nixpkgs.follows = "system-flake/nixpkgs";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
      ...
    }:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        overlay = self: super: {
          python3Packages = super.python3Packages.overrideScope (
            pySelf: pySuper:
            let
              callPackage = pySelf.callPackage;
            in
            {
              pdftext = callPackage ./pdftext-pkg/pdftext.nix { };
              robust-downloader = callPackage ./robust-downloader-pkg/robust-downloader.nix { };
              fasttext-predict = callPackage ./fasttext-predict-pkg/fasttext-predict.nix { };
              fast-langdetect = callPackage ./fast-langdetect-pkg/fast-langdetect.nix { };
              qwen-vl-utils = callPackage ./qwen-vl-utils-pkg/qwen-vl-utils.nix { };
              decord = callPackage ./decord-pkg/decord-py.nix { };
              mineru-vl-utils = callPackage ./mineru-vl-utils-pkg/mineru-vl-utils.nix { };
              mistral-common = callPackage ./mistral-common-pkg/mistral-common.nix { };
              mlx = callPackage ./mlx-pkg/mlx.nix { };
              mlx-vlm = callPackage ./mlx-vlm-pkg/mlx-vlm.nix { };
              gradio-client = callPackage ./gradio-pkg/client.nix { };
              gradio = callPackage ./gradio-pkg/gradio.nix { };
              vllm = callPackage ./vllm-pkg/vllm.nix { };
              opentelemetry-semantic-conventions-ai = callPackage ./opentelemetry-semantic-conventions-ai-pkg/opentelemetry-semantic-conventions-ai.nix { };
              mineru = callPackage ./mineru-pkg/mineru.nix {};
            }
          );

          decord-cpp = self.callPackage ./decord-pkg/decord-cpp.nix { };
        };

        pkgs = import nixpkgs {
          inherit system;
          overlays = [ overlay ];
          config = {
            allowUnfree = true;
          };
        };
      in
      {
        packages = with pkgs.python3Packages; {
          default = mineru;
          mineru = mineru;
          pdftext = pdftext;
          robust-downloader = robust-downloader;
          fasttext-predict = fasttext-predict;
          fast-langdetect = fast-langdetect;
          qwen-vl-utils = qwen-vl-utils;
          decord-cpp = pkgs.decord-cpp;
          decord = decord;
          mineru-vl-utils = mineru-vl-utils;
          mlx = mlx;
          mlx-vlm = mlx-vlm;
          gradio = gradio;
          gradio-client = gradio-client;
          vllm = vllm;
          mistral-common = mistral-common;
          opentelemetry-semantic-conventions-ai = opentelemetry-semantic-conventions-ai;
        };

        devShells.default = pkgs.mkShell {
          buildInputs =
            with pkgs.python3Packages;
            [
              mineru
            ]
            ++ mineru.optional-dependencies.all;
          shellHook = ''
            export VLLM_CPU_KVCACHE_SPACE=40
            export VLLM_CPU_NUM_OF_RESERVED_CPU=2
          '';
        };

        apps = with pkgs.python3Packages; {
          mineru = {
            type = "app";
            program = "${mineru}/bin/mineru";
          };
        };
      }
    );
}
