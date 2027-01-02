{
  config,
  lib,
  pkgs,
  claude_desktop,
  ...
}:
{
  imports = [
    ../common.nix
  ];
  networking = {
    hostName = "polar-fox";
    firewall = {
      enable = false;
    };

    wireless.iwd.enable = true;
    wireless.iwd.settings = {
      Network = {
        EnableIPv6 = true;
        RoutePriorityOffset = 300;
      };
      Settings = {
        AutoConnect = true;
      };
    };
    networkmanager.wifi.backend = "iwd";
  };

  environment.systemPackages = [
    # pkgs.lychee-slicer # testing
    pkgs.platformio # testing
    pkgs.python3 # testing
    claude_desktop
  ];

  # networking.extraHosts = ''
  #   167.99.19.178 keycloak.mcorecode.com
  # '';

  roles = {
    "3d" = {
      enable = false;
    };
    cad = {
      enable = true;
    };
    docker = {
      enable = true;
    };
    dev = {
      enable = true;
      android = true;
      sshfs = true;
    };
    desktop = {
      enable = true;
      loginManager = true;
      syncthing = true;
    };
    games = {
      enable = true;
      server = true;
    };
    mccDev = {
      enable = true;
      use_netbird = true;
    };
    twingate = {
      enable = false;
    };
    videoEditing = {
      enable = true;
    };
    virtualisation = {
      enable = true;
    };
    wine = {
      enable = true;
    };
    soap = {
      enable = false;
    };
    media-lib = {
      enable = true;
    };
    logitech = {
      enable = false;
    };
    razer = {
      enable = true;
    };
    vr = {
      enable = true;
    };
    officeWg = {
      enable = true;
      address = "192.168.250.2/32";
      privateKeyFile = config.age.secrets.polarFoxCgWgPk.path;
    };
    directWg = {
      enable = true;
    };
    work = {
      enable = true;
    };
    wireshark = {
      enable = true;
    };
    zerotier = {
      enable = true;
    };
  };
}
