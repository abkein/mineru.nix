{
  packages,
  homeManager ? false,
}:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.mineru;
  common = import ./common.nix { inherit lib pkgs packages; };
  directory =
    default: description:
    lib.mkOption {
      type = lib.types.nullOr lib.types.externalPath;
      inherit default description;
    };
  environment =
    common.environment cfg.settings
    // lib.optionalAttrs (cfg.homeDir != null) { MINERU_HOME = cfg.homeDir; };
  wrapperArgs = lib.concatLists (
    lib.mapAttrsToList (name: value: [
      "--set-default"
      name
      value
    ]) environment
  );
  cli =
    if environment == { } then
      cfg.package
    else
      pkgs.symlinkJoin {
        name = "${cfg.package.name}-cli";
        paths = [ cfg.package ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          for cli in "$out"/bin/mineru*; do
            wrapProgram "$cli" ${lib.escapeShellArgs wrapperArgs}
          done
        '';
        meta.mainProgram = "mineru";
      };
in
{
  options.programs.mineru = common.options // {
    enable = lib.mkEnableOption "the MinerU command-line tools";
    homeDir =
      directory (if homeManager then "${config.xdg.configHome}/mineru" else null)
        "MinerU configuration and document-library directory (MINERU_HOME). Null uses MinerU's own default.";
    modelsDir = directory (
      if homeManager then "${config.xdg.cacheHome}/mineru" else null
    ) "Default model directory (MINERU_MODEL_BASE_DIR). Null uses MinerU's own default.";
  };

  config = lib.mkIf cfg.enable (
    lib.mkMerge [
      {
        programs.mineru.settings.model.base_dir = lib.mkIf (cfg.modelsDir != null) (
          lib.mkDefault cfg.modelsDir
        );
      }
      (if homeManager then { home.packages = [ cli ]; } else { environment.systemPackages = [ cli ]; })
    ]
  );
}
