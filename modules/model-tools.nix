{
  cfg,
  lib,
  pkgs,
}:
let
  inherit (lib) mkOption types;
  python = cfg.package.pythonModule;
  pythonPath = python.pkgs.makePythonPath [ cfg.package ];
  optional =
    type: description:
    mkOption {
      type = types.nullOr type;
      default = null;
      inherit description;
    };
  target = types.submodule {
    imports = [
      (lib.mkAliasOptionModule [ "small-backend" ] [ "small_backend" ])
      (lib.mkAliasOptionModule [ "vlm-engine" ] [ "vlm_engine" ])
    ];
    options = {
      repo = optional types.nonEmptyStr "MinerU repository name.";
      tier = optional (types.enum [
        "basic"
        "standard"
      ]) "Model tier. Defaults to standard for a backend selection.";
      small_backend = optional (types.enum [
        "auto"
        "onnx"
        "torch"
      ]) "Small-model backend.";
      vlm_engine = optional (types.enum [
        "auto"
        "llama-cpp"
        "llama_cpp"
        "vllm"
        "lmdeploy"
        "mlx"
      ]) "VLM engine.";
    };
  };
  modelPackage =
    name: src:
    pkgs.runCommand "mineru-model-${name}"
      {
        inherit src;
        PYTHONPATH = pythonPath;
      }
      ''
        export MINERU_HOME="$TMPDIR/home"
        export MINERU_MODEL_BASE_DIR="$TMPDIR/models"
        ${python.interpreter} ${./model-package.py} ${lib.escapeShellArg name} "$src" "$out"
      '';
  packages = lib.mapAttrs modelPackage cfg.models.packages;
  root =
    lib.throwIf (!(types.externalPath.check cfg.settings.model.base_dir))
      "MinerU model packages require an absolute model cache path outside the Nix store."
      cfg.settings.model.base_dir;
  manifest = pkgs.writeText "mineru-prefetch.json" (
    builtins.toJSON {
      targets =
        if cfg.prefetch.models == null then
          null
        else
          map (t: {
            inherit (t)
              repo
              tier
              small_backend
              vlm_engine
              ;
          }) cfg.prefetch.models;
      api = cfg.api.enable;
      apiTier = cfg.api.tier;
      vlm = cfg.vlm.enable;
      vlmEngine = cfg.vlm.engine;
      packaged = builtins.attrNames packages;
    }
  );
in
{
  options = {
    models = {
      packages = mkOption {
        type = types.addCheck (types.attrsOf types.package) (
          ps: lib.all (name: builtins.match "[A-Za-z0-9][A-Za-z0-9._-]*" name != null) (builtins.attrNames ps)
        );
        default = { };
        description = "Model repository names mapped to Nix derivations containing their complete snapshots.";
      };
      huggingFaceTokenFile = optional types.externalPath "Runtime file containing the Hugging Face download token.";
      environmentFile = optional types.externalPath "Runtime environment file for model fetching, including provider and proxy settings.";
    };
    prefetch = {
      enable = lib.mkEnableOption "verifying and fetching models before MinerU inference services start";
      models = mkOption {
        type = types.nullOr (types.listOf (types.coercedTo types.str (repo: { inherit repo; }) target));
        default = null;
        example = [
          "MinerU-4_models_torch"
          {
            tier = "standard";
            small_backend = "onnx";
            vlm_engine = "llama-cpp";
          }
        ];
        description = "Repository names or tier/backend selections. Null infers the needs of the enabled API and VLM services.";
      };
    };
  };

  mountPoints = map (name: "${root}/${name}") (builtins.attrNames packages);
  binds = lib.mapAttrsToList (
    name: pkg: builtins.toJSON (lib.replaceStrings [ "%" ] [ "%%" ] "${pkg}:${root}/${name}")
  ) packages;

  prefetchScript = ''
    export PYTHONPATH=${lib.escapeShellArg pythonPath}
    exec ${python.interpreter} ${./prefetch.py} ${manifest}
  '';
}
