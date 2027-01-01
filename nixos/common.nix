# Common config shared among all machines
{
  pkgs,
  hostName,
  lib,
  ...
}:
{
  system.stateVersion = "24.05";

  imports = [ ./roles ];
  nixpkgs.config = {
    allowUnfree = true;
    allowBroken = true;
    # nixpkgs flags gtk2 for removal before 27.05, and allowBroken does not
    # cover these problem notices. onlyoffice-desktopeditors still pulls it
    # into its FHS env; drop this once it no longer does.
    problems.handlers."gtk+".broken = "warn";
    permittedInsecurePackages = [
      "electron-25.9.0"
      "electron-39.8.10"
    ];
  };

  nix = {
    gc = {
      automatic = true;
      options = "--delete-older-than 7d";
    };
    optimise.automatic = false;
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      trusted-users = [ "wexder" ];
      substituters = [
        "https://nix-community.cachix.org?priority=1"
        "https://numtide.cachix.org?priority=2"
        "https://cache.nixos.org?priority=3"
        "https://hyprland.cachix.org"
      ];
      trusted-substituters = [ "https://hyprland.cachix.org" ];
      trusted-public-keys = [
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "numtide.cachix.org-1:2ps1kLBUWjxIneOy1Ik6cQjb41X0iXVXeHigGmycPPE="
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
      ];
    };
  };
  programs.nix-ld.enable = true;
  programs.appimage = {
    enable = true;
    binfmt = true;
  };

  # latest kernel
  boot.kernelPackages = lib.mkDefault pkgs.linuxPackages_latest;

  time.timeZone = "Europe/Prague";
  networking.hostName = hostName;
  networking.networkmanager.enable = lib.mkDefault true;
  services.resolved.enable = true;

  environment.systemPackages = [
    pkgs.git
    pkgs.git-lfs
    pkgs.tmux
    pkgs.tmux-sessionizer
    pkgs.htop
    pkgs.jq
    pkgs.neovim
    pkgs.imagemagick # nvim images
    pkgs.ghostscript # nvim pdf
    pkgs.mermaid-cli # nvim diagrams
    pkgs.tree-sitter
    pkgs.wget
    pkgs.curl
    pkgs.lazydocker
    pkgs.lazygit
    pkgs.unzip
    pkgs.ripgrep
    pkgs.fwupd
    pkgs.nfs-utils
    pkgs.age
    pkgs.ssh-to-age
    pkgs.nushell
    pkgs.zig # CC compiler
  ];

  environment.sessionVariables = {
    EDITOR = "nvim";
  };

  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = "yes";
    };
  };

  programs.mosh = {
    enable = true;
  };

  security.polkit = {
    enable = true;
  };

  users.mutableUsers = true; # TODO find better solution
  users.users.wexder = {
    isNormalUser = true;
    home = "/home/wexder";
    description = "wexder";
    extraGroups = [ "wheel" ];
    hashedPasswordFile = lib.mkDefault "/etc/passwordFile-wexder";
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMkKyMS0O7nzToTh/3LCrwJB++zc29R8U6UlzfzT0xV9"
    ];
  };

  environment.shells = with pkgs; [ zsh ];
  users.defaultUserShell = pkgs.zsh;
  programs.zsh.enable = true;
  systemd.oomd.enable = true;

  # disk automount
  services.devmon.enable = true;
  services.gvfs.enable = true;
  services.udisks2.enable = true;
  services.fwupd.enable = true;

  age = {
    secrets = {
      transmissionWgPk.file = ./secrets/transmission_wg_pk.age;
      transmissionWgPub.file = ./secrets/transmission_wg_pub.age;
      polarFoxCgWgPk.file = ./secrets/polar_fox_cg_wg_pk.age;
      snowballWgPk.file = ./secrets/snowball_cg_wg_pk.age;
      walrusWgPk = {
        file = ./secrets/walrus_cg_wg_pk.age;
      };
      puffinWgPk.file = ./secrets/puffin_cg_wg_pk.age;
      attic_env.file = ./secrets/attic.age;
      gdBikeshWg.file = ./secrets/wg_gd_bikest.age;
      oictOpenvpn.file = ./secrets/oict_openvpn.age;
    };

    identityPaths = [
      "/home/wexder/.ssh/age"
    ];
  };

  # Mandatory
  i18n.defaultLocale = "en_US.UTF-8";

  # Optionally (BEWARE: requires a different format with the added /UTF-8)
  i18n.supportedLocales = [
    "all"
  ];

  # WebDAV
  #   services.davfs2.enable = true;
  #   systemd.mounts = [
  #   {
  #     enable = true;
  #     description = "Webdav mount point";
  #     after = [ "network-online.target" ];
  #     wants = [ "network-online.target" ];
  #
  #     what = "https://$fqdn/remote.php/dav/files/$myuser";
  #     where = "/mnt/nextcloud";
  #     options = uid=1000,gid=1000,file_mode=0664,dir_mode=2775
  #     type = "davfs";
  #     mountConfig.TimeoutSec = 15;
  #   }
  # ];
}
