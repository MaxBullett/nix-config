{
  lib,
  pkgs,
  ...
}:
let
  inherit (lib)
    mkEnableOption
    mkIf
    mkOption
    types
    ;

  nodeHomeModule =
    {
      config,
      ...
    }:
    let
      cfg = config.domains.development.node;
    in
    {
      options.domains.development.node = {
        enable = mkEnableOption "Node.js runtime";

        package = mkOption {
          type = types.package;
          default = pkgs.nodejs;
          description = "Node.js package to install (bundles npm and npx)";
          example = lib.literalExpression "pkgs.nodejs_22";
        };
      };

      config = mkIf cfg.enable {
        home.packages = [ cfg.package ];
      };
    };
in
{
  config = {
    home-manager.sharedModules = [ nodeHomeModule ];
  };
}
