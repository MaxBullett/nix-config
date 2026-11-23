{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib)
    filterAttrs
    mapAttrs
    mkEnableOption
    mkIf
    mkMerge
    mkOption
    types
    ;

  enabledUsers = filterAttrs (
    _: userCfg: userCfg.domains.applications.figma-linux.enable or false
  ) config.home-manager.users;

  anyEnabled = enabledUsers != { };

  figmaLinuxHomeModule =
    { config, ... }:
    let
      cfg = config.domains.applications.figma-linux;
    in
    {
      options.domains.applications.figma-linux = {
        enable = mkEnableOption "Figma desktop application";

        enableFontAgent = mkOption {
          type = types.bool;
          default = true;
          description = ''
            Run figma-agent as a socket-activated user service on 127.0.0.1:44950.
            Figma's "Installed by you" fonts come from this local helper, which
            serves fonts found via fontconfig (i.e. fonts.packages).
          '';
        };
      };

      # Mirrors upstream's files/figma-agent.{socket,service}; the nixpkgs package
      # doesn't install them.
      config = mkIf (cfg.enable && cfg.enableFontAgent) {
        systemd.user.sockets.figma-agent = {
          Unit.Description = "Figma Agent for Linux Socket";
          Socket.ListenStream = "127.0.0.1:44950";
          Install.WantedBy = [ "sockets.target" ];
        };

        systemd.user.services.figma-agent = {
          Unit = {
            Description = "Figma Agent for Linux Service";
            Requires = [ "figma-agent.socket" ];
          };
          Service = {
            Type = "exec";
            ExecStart = lib.getExe pkgs.figma-agent;
          };
        };
      };
    };
in
{
  config = mkMerge [
    {
      home-manager.sharedModules = [ figmaLinuxHomeModule ];
    }

    (mkIf anyEnabled {
      environment.systemPackages = [ pkgs.figma-linux ];
    })

    (mkIf (anyEnabled && (config.domains.storage.btrfs.preservation.enable or false)) {
      domains.storage.btrfs.preservation.mounts."/persist" = {
        users = mapAttrs (username: _: {
          directories = [
            ".config/figma-linux"
          ];
        }) enabledUsers;
      };
    })
  ];
}
