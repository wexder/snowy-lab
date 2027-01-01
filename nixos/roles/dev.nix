{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.roles.dev;
in
{
  options.roles.dev = {
    enable = lib.mkEnableOption "Enable dev tools";
    android = lib.mkEnableOption "Enable android dev tools";
    direnvTTL = lib.mkOption {
      type = lib.types.int;
      default = 30;
      description = "Delete .direnv dirs under ~/development not used for this many days, so nix.gc can collect their roots";
    };
    sshfs = lib.mkEnableOption "Enable polar bear sshfs mount";
  };

  config = lib.mkIf cfg.enable {
    programs.direnv = {
      enable = true;
      loadInNixShell = true;
      nix-direnv = {
        enable = true;
      };
    };

    # nix-direnv reads its cached .rc on every entry, so with relatime the newest
    # atime inside .direnv tells us when the shell was last used
    systemd.user.services.direnv-prune = {
      description = "Prune stale .direnv dirs";
      unitConfig.ConditionPathIsDirectory = "%h/development";
      serviceConfig.Type = "oneshot";
      path = [ pkgs.findutils pkgs.coreutils ];
      script = ''
        find "$HOME/development" -type d -name .direnv -prune -print0 |
          while IFS= read -r -d "" dir; do
            if [ -z "$(find "$dir" -maxdepth 1 -atime -${toString cfg.direnvTTL} -print -quit)" ]; then
              echo "removing $dir"
              rm -rf "$dir"
            fi
          done
      '';
    };
    systemd.user.timers.direnv-prune = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnCalendar = "daily";
        Persistent = true;
      };
    };
  };
}
