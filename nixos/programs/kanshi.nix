{
  config,
  ...
}:
{
  services.kanshi = {
    # Hosts add their own profiles. One without any keeps Hyprland's monitor
    # rules instead of running kanshi.
    enable = config.services.kanshi.settings != [ ];
    systemdTarget = "hyprland-session.target";
  };
}
