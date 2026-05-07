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
              pdftext = callPackage ./pdftext.nix { };
              robust-downloader = callPackage ./robust-downloader.nix { };
              fasttext-predict = callPackage ./fasttext-predict.nix { };
              fast-langdetect = callPackage ./fast-langdetect.nix { };
              qwen-vl-utils = callPackage ./qwen-vl-utils.nix { };
              decord = callPackage ./decord-pkg/decord-py.nix { };
              mineru-vl-utils = callPackage ./mineru-vl-utils.nix { };
              mistral-common = callPackage ./mistral-common.nix { };
              vllm = callPackage ./vllm-pkg/vllm.nix {
                cudaSupport = false;
                rocmSupport = false;
              };
              # torch = pySuper.torch.override { rocmSupport = true; };
              opentelemetry-semantic-conventions-ai = callPackage ./opentelemetry-semantic-conventions-ai.nix { };
              # lmdeploy = callPackage ./lmdeploy.nix {
              #   # Enable all optional dependencies by default
              #   enableLite = true;
              #   enableServe = true;
              #   enableFlashLinearAttention = true;
              #   enableTriton = true;
              # };
              # mmengine = callPackage ./mmengine.nix { };
              # doclayout-yolo = callPackage ./doclayout-yolo.nix { };
              # thop = callPackage ./thop.nix { };
              # flash-linear-attention = callPackage ./flash-linear-attention.nix { };
              # tilelang = callPackage ./tilelang.nix { };
              mineru = callPackage ./mineru.nix {};
              #   transformers = pySuper.transformers_4.override { huggingface-hub = pySuper.huggingface-hub_0;};
              #   huggingface-hub = pySuper.huggingface-hub_0;
              # };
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
          # lmdeploy = lmdeploy;
          # mmengine = mmengine;
          # flash-linear-attention = flash-linear-attention;
          # tilelang = tilelang;
          vllm = vllm;
          mistral-common = mistral-common;
          opentelemetry-semantic-conventions-ai = opentelemetry-semantic-conventions-ai;
          # torch = torch;
          # doclayout-yolo = doclayout-yolo;
          # thop = thop;
        };

        devShells.default = pkgs.mkShell {
          buildInputs =
            with pkgs.python3Packages;
            [
              mineru
              mistral-common
            ]
            ++ mineru.optional-dependencies.all
            ++ mistral-common.optional-dependencies.all;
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
