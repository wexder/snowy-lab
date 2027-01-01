{
  config,
  pkgs,
  lib,
  ...
}: let
  cfg = config.roles.flatpak;
in {
  options.roles.flatpak = {
    enable = lib.mkEnableOption "Enable flatpak";
  };

  config =
    lib.mkIf cfg.enable
    {
      services.flatpak.enable = true;

      # The Flatpak module insists on system-level portals. Same backends as
      # the home-manager ones in programs/desktop.nix and programs/hyprland.nix.
      xdg.portal = {
        enable = true;
        extraPortals = [
          pkgs.xdg-desktop-portal-gtk
          pkgs.xdg-desktop-portal-hyprland
        ];
        config.hyprland.default = [
          "hyprland"
          "gtk"
        ];
      };
    };
}
