{
  lib,
  pkgs,
  packages,
}:
let
  inherit (lib) mkOption types;
in
{
  options = {
    package = lib.mkPackageOption packages.${pkgs.stdenv.hostPlatform.system} "mineru" {
      pkgsText = "mineru.packages.${pkgs.stdenv.hostPlatform.system}";
    };
    settings = mkOption {
      type = types.attrsOf types.anything;
      default = { };
      example = {
        model.onnx_device = "cpu";
      };
      description = ''
        MinerU configuration fields, nested as in config.yaml. String, boolean,
        and numeric values are passed as MINERU_* environment defaults.
        Values in this option are public in the Nix store.
      '';
    };
  };

  environment =
    settings:
    builtins.listToAttrs (
      lib.mapAttrsToListRecursiveCond (_: value: !lib.isDerivation value) (
        path: value:
        let
          field = lib.concatStringsSep "." path;
        in
        if !lib.all (key: builtins.match "[a-z][a-z0-9_]*" key != null) path then
          throw "Invalid MinerU setting name: ${field}"
        else
          lib.nameValuePair ("MINERU_" + lib.toUpper (lib.concatStringsSep "_" path)) (
            if builtins.isString value then
              value
            else if builtins.isBool value || builtins.isInt value || builtins.isFloat value then
              builtins.toJSON value
            else
              throw "MinerU setting ${field} requires a string, boolean, or number"
          )
      ) settings
    );
}
