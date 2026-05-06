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
              vllm = callPackage ./vllm-pkg/vllm.nix { };
              lmdeploy = callPackage ./lmdeploy.nix {
                # Enable all optional dependencies by default
                enableLite = true;
                enableServe = true;
                enableFlashLinearAttention = true;
                enableTriton = true;
                enableTurbomind = true;
                cudaSupport = true;
              };
              mmengine = callPackage ./mmengine.nix { };
              doclayout-yolo = callPackage ./doclayout-yolo.nix { };
              flash-linear-attention = callPackage ./flash-linear-attention.nix {

              };
              tilelang = callPackage ./tilelang.nix { };
              # patchelf-pypi = callPackage ./patchelf-pypi-pkg/patchelf-pypi.nix { };
              mineru = callPackage ./mineru.nix {
                # Enable optional backends as needed:
                # enableVLM = true;
                # enablePipeline = true;
                # enableAPI = true;
                # enableGradio = true;
              };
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
          # decord-cpp-debug = self.packages.${system}.decord-cpp.overrideAttrs (old: {
          #   nativeBuildInputs =
          #     (old.nativeBuildInputs or [ ])
          #     ++ (with pkgs; [
          #       breakpointHook
          #       tree
          #     ]);
          #   postInstall = ''
          #     echo "Forcing breakpoint at start of installPhase"
          #     exit 1
          #   '';
          #   # preFixup = ''
          #   #   echo "Forcing breakpoint at start of installPhase"
          #   #   exit 1
          #   # '';
          # });
          decord = decord;
          mineru-vl-utils = mineru-vl-utils;
          lmdeploy = lmdeploy;
          mmengine = mmengine;
          flash-linear-attention = flash-linear-attention;
          tilelang = tilelang;
          vllm = vllm;
          doclayout-yolo = doclayout-yolo;
          # patchelf-pypi = patchelf-pypi;
        };

        devShells.default = pkgs.mkShell {
          buildInputs = with pkgs.python3Packages; [
            mineru
            python
            # pip
          ];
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
