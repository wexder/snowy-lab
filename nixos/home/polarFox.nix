{
  config,
  lib,
  pkgs,
  ...
}:
{
  imports = [
    ../programs/ghostty.nix
    ../programs/git.nix
    ../programs/desktop.nix
    ../programs/hyprland.nix
    ../programs/virtManager.nix
    ../programs/zsh.nix
    ./common.nix
  ];

  roles = {
    desktop = {
      enable = true;
      scale = 1.33;
    };

    # The shell is a home-manager module, so it is configured here rather than
    # in nixos/hosts/polarFox.nix with the system-level roles.
    quickshell = {
      enable = true;
    };
  };

  # Let fullscreen games skip the compositor. 2 limits it to windows that
  # declare themselves games; 1 would include every fullscreen window.
  wayland.windowManager.hyprland.extraConfig = lib.mkAfter ''
    hl.config({ render = { direct_scanout = 2 } })
  '';
}
