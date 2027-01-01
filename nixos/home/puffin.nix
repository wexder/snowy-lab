{
  config,
  options,
  pkgs,
  ...
}:
{
  imports = [
    ../programs/ghostty.nix
    ../programs/git.nix
    ../programs/desktop.nix
    # ../programs/sway.nix
    ../programs/hyprland.nix
    ../programs/virtManager.nix
    ../programs/zsh.nix
    ./common.nix
  ];

  roles = {
    desktop = {
      enable = true;
      kind = "hyprland";
      scale = 1.5;
      # Solid backgrounds for the terminal, GTK apps and zathura. Text over a
      # see-through window picks up the wallpaper behind it, which costs
      # contrast exactly where the eye is reading.
      opacity = 1.0;
      # The terminal keeps a hint of the wallpaper; at 90% it stays readable.
      terminalOpacity = 0.9;
    };

    # The shell is a home-manager module, so it is configured here rather than
    # in nixos/hosts/polarFox.nix with the system-level roles.
    quickshell = {
      enable = true;
      # The panel is an OLED: pure black stays (those pixels are off), but
      # near-white text on true black glows and smears when scrolling. A
      # slightly dimmer, faintly warm off-white still gives ~14:1 contrast.
      # Setting any key replaces the whole default, so it is merged in.
      colors = options.roles.quickshell.colors.default // {
        text = "#E2DCDE";
        subtext = "#BDB2B6";
      };
    };
  };

  # Warmer, slightly dimmer screen in the evening. hyprsunset works in gamma,
  # so it applies on top of the panel brightness rather than lowering it,
  # which keeps the OLED out of its low-brightness PWM range.
  #
  # The control centre's night light switch overrides the schedule until the
  # next profile starts (quickshell/services/NightLight.qml). The day profile
  # is 6500K rather than `identity`: the two look the same, but only a
  # temperature shows up in `hyprctl hyprsunset temperature`, which is how the
  # switch tells whether the tint is on.
  services.hyprsunset = {
    enable = true;
    settings.profile = [
      {
        time = "7:00";
        temperature = 6500;
        gamma = 1.0;
      }
      {
        time = "19:00";
        temperature = 4800;
      }
      {
        time = "21:30";
        temperature = 3800;
        gamma = 0.9;
      }
    ];
  };

  # Layouts kanshi applies when exactly this set of monitors is connected.
  # External outputs are matched by description so the dock's connector
  # numbering doesn't matter. The internal panel reports no serial, which
  # kanshi spells "Unknown", so it is matched by its fixed connector instead.
  #
  # Both profiles match the same monitors, so kanshi applies the first one on
  # hotplug; `kanshictl switch samsung-only` turns the laptop panel off and
  # `kanshictl switch samsung-ultrawide` brings it back.
  services.kanshi.settings =
    let
      samsung = {
        criteria = "Samsung Electric Company C34J79x H4ZN900226";
        mode = "3440x1440@99.982Hz";
        position = "0,0";
        scale = 1.0;
      };
    in
    [
      {
        profile.name = "samsung-ultrawide";
        profile.outputs = [
          samsung
          {
            criteria = "eDP-1";
            position = "3440,0";
            scale = 1.5;
          }
        ];
      }
      {
        profile.name = "samsung-only";
        profile.outputs = [
          samsung
          {
            criteria = "eDP-1";
            status = "disable";
          }
        ];
      }
    ];
}
