{
  description = "MinerU document parser";

  inputs = {
    # system-flake.url = "git+file:/home/kein/nixos-configuration?ref=master";
    # nixpkgs.follows = "system-flake/nixpkgs";
    # flake-parts.follows = "system-flake/flake-parts";

    nixpkgs.url = "github:NixOS/nixpkgs";
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{ flake-parts, nixpkgs, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];

      flake.nixosModules.default = {
        imports = [
          (import ./modules/program.nix { inherit (inputs.self) packages; })
          (import ./modules/services.nix { inherit (inputs.self) packages; })
        ];
      };
      flake.homeModules.default = import ./modules/program.nix {
        inherit (inputs.self) packages;
        homeManager = true;
      };

      flake.overlays.default = _: prev: {
        pythonPackagesExtensions = prev.pythonPackagesExtensions ++ [
          (pyFinal: pyPrev: {
            docvortex = pyFinal.callPackage ./pkgs/docvortex {
              pypdf = pyFinal.callPackage ./pkgs/pypdf { };
            };
            fastapi-offline = pyFinal.callPackage ./pkgs/fastapi-offline { };
            mathml2omml = pyFinal.callPackage ./pkgs/mathml2omml { };
            metafile-render = pyFinal.callPackage ./pkgs/metafile-render { };
            mineru = pyFinal.callPackage ./pkgs/mineru {
              vllm = pyFinal.callPackage ./pkgs/vllm { gpuTargets = [ "gfx1150" ]; };
            };
            mineru-llama-cpp = pyFinal.callPackage ./pkgs/mineru-llama-cpp { };
            mineru-magika = pyFinal.callPackage ./pkgs/mineru-magika { };
            mineru-vl-utils = pyFinal.callPackage ./pkgs/mineru-vl-utils { };
            onnxruntime-ep-webgpu = pyFinal.callPackage ./pkgs/onnxruntime-ep-webgpu { };
            pypptx-with-oxml = pyFinal.callPackage ./pkgs/pypptx-with-oxml { };
            rl-accel = pyFinal.callPackage ./pkgs/rl-accel { };

            # Gradio 6.29's test suite uses the MCP 1.x API.
            gradio = pyPrev.gradio.override { mcp = pyFinal.mcp_1; };
            modelscope = pyFinal.callPackage ./pkgs/modelscope { inherit (pyPrev) modelscope; };
            modelscope-hub = pyFinal.callPackage ./pkgs/modelscope-hub { inherit (pyPrev) modelscope-hub; };
          })
        ];
      };

      perSystem =
        { pkgs, system, ... }:
        let
          inherit (pkgs.python3Packages) mineru;
          rocmMineru = (mkPkgs true).python3Packages.mineru;
          mkPkgs =
            rocmSupport:
            import nixpkgs {
              inherit system;
              overlays = [ inputs.self.overlays.default ];
              config = {
                inherit rocmSupport;
                allowUnfreePredicate = pkg: nixpkgs.lib.getName pkg == "mineru";
              };
            };
        in
        {
          _module.args.pkgs = mkPkgs false;

          packages = {
            inherit mineru;
            default = mineru;
          }
          // nixpkgs.lib.optionalAttrs (system == "x86_64-linux") {
            mineru-rocm = rocmMineru.override { withTorch = true; };
            mineru-full = mineru.override { withVllm = true; };
            mineru-rocm-full = rocmMineru.override { withVllm = true; };
          };

          apps =
            let
              app = {
                type = "app";
                program = "${mineru}/bin/mineru";
                inherit (mineru) meta;
              };
            in
            {
              mineru = app;
              default = app;
            };

          checks = {
            inherit mineru;
          }
          // nixpkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
            services = import ./tests/services.nix {
              inherit pkgs;
              inherit (nixpkgs) lib;
              module = inputs.self.nixosModules.default;
            };
          };
          devShells.default = pkgs.mkShell {
            packages = [ (pkgs.python3.withPackages (ps: [ ps.mineru ])) ];
          };
        };
    };
}
