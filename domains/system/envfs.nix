{
  config,
  lib,
  ...
}:
let
  inherit (lib) mkEnableOption mkIf;

  cfg = config.domains.system.envfs;
in
{
  options.domains.system.envfs = {
    enable = mkEnableOption ''
      envfs, a FUSE filesystem on /bin and /usr/bin that resolves executables
      through PATH, so scripts with FHS shebangs like #!/bin/bash work
    '';
  };

  config = mkIf cfg.enable {
    services.envfs.enable = true;
  };
}
