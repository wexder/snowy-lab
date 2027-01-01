{
  config,
  options,
  lib,
  pkgs,
  ...
}:
let
  # Some hosts pull this module in without picking a desktop kind.
  kind = if options.roles.desktop.kind.isDefined then config.roles.desktop.kind else null;
in
{
  services.kanshi = {
    # Hosts add their own profiles; the ones below predate Hyprland and only
    # apply under sway, so a Hyprland host without any of its own keeps
    # Hyprland's monitor rules instead of running kanshi.
    enable = kind == "sway" || config.services.kanshi.settings != [ ];
    systemdTarget = if kind == "hyprland" then "hyprland-session.target" else "sway-session.target";

    settings = lib.optionals (kind == "sway") [
      {
        profile.outputs = [
          {
            criteria = "eDP-1";
            scale = 1.2;
            mode = "2880x1800@48Hz";
          }
        ];
      }
      {
        profile.outputs = [
          {
            criteria = "eDP-1";
            scale = 1.4;
            position = "5600,1231";
          }
          {
            criteria = "DP-8";
            mode = "3840x2160";
            position = "0,0";
          }
          {
            criteria = "DP-3";
            mode = "3440x1440";
            position = "2160,1231";
          }
        ];
      }
      {
        profile.outputs = [
          {
            criteria = "eDP-1";
            scale = 1.4;
            position = "5600,1231";
          }
          {
            criteria = "DP-9";
            mode = "3840x2160";
            position = "0,0";
          }
          {
            criteria = "DP-6";
            mode = "3440x1440";
            position = "2160,1231";
          }
        ];
      }
    ];
  };
}
