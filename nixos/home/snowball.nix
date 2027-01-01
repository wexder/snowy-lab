{
  config,
  pkgs,
  ...
}:
{
  imports = [
    ../programs/ghostty.nix
    ../programs/git.nix
    ../programs/sway.nix
    ../programs/zsh.nix
    ./common.nix
  ];

  roles.desktop = {
    enable = true;
    kind = "sway";
  };
}
