{
  config,
  pkgs,
  lib,
  claude,
  ...
}:
let
  cfg = config.roles."ai";
in
{
  options.roles."ai" = {
    enable = lib.mkEnableOption "Enable AI agents";
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [
      claude.default
      pkgs.codex
      pkgs.uv
    ];
  };
}
