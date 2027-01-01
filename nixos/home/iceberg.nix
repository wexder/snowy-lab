{
  config,
  pkgs,
  ...
}: {
  imports = [
    ../programs/ghostty.nix
    ../programs/git.nix
    ../programs/hyprland.nix
    ../programs/zsh.nix
    # ../programs/bambu.nix
    ./common.nix
  ];

  roles = {
    desktop = {
      enable = true;
      scale = 1.2;
    };
    quickshell = {
      enable = true;
    };
  };
}
