{
  pkgs,
  config,
  ...
}:
{
  imports = [
    ../common.nix
  ];
  networking = {
    hostName = "polar-bear";
    firewall = {
      enable = false;
    };

    # wireless.iwd.enable = true;
    wireless.iwd.settings = {
      Network = {
        EnableIPv6 = true;
        RoutePriorityOffset = 300;
      };
      Settings = {
        AutoConnect = true;
      };
    };
  };

  networking.hosts = {
    "100.98.209.33" = [
      "odds-stream-api-stage.feedstream.org"
      "agp-externaladmin.bcapps.net"
      "translations-rmq.feedstream.org"
      "translations-api.feedstream.org"
    ];
  };

  # Needed for tmux
  environment.systemPackages = [
    pkgs.ghostty
    pkgs.attic-client
  ];

  services.syncthing = {
    enable = true;
    user = "wexder";
    dataDir = "/home/wexder/.config/syncthing";
    settings = {
      folders = {
        "thunderbird" = {
          id = "thunderbird";
          path = "/home/wexder/.thunderbird/";
          devices = [
            "polar-fox"
            "walrus"
            "snowflake"
            "snowball"
            "iceberg"
            "puffin"
          ];
        };
        "documents" = {
          id = "documents";
          path = "/home/wexder/documents/";
          devices = [
            "polar-fox"
            "walrus"
            "snowflake"
            "snowball"
            "iceberg"
            "puffin"
          ];
        };
        "dbeaver" = {
          id = "dbeaver";
          path = "/home/wexder/.local/share/DBeaverData/workspace6";
          devices = [
            "polar-fox"
            "walrus"
            "snowflake"
            "snowball"
            "iceberg"
            "puffin"
          ];
        };
        "obsidian" = {
          id = "obsidian";
          path = "/home/wexder/obsidian/";
          devices = [
            "polar-fox"
            "walrus"
            "pixel"
            "snowflake"
            "snowball"
            "iceberg"
            "puffin"
          ];
        };
      };
      devices = {
        polar-fox = {
          id = "FHRP2RE-BSZNAWT-MF4HYCQ-T2GBKNF-IDTUUUQ-BHY3PWA-WJDQO36-JTSLXQ5";
        };
        walrus = {
          id = "ZPVTWIR-CJTCRIV-Q7AAP7C-UGIRTRZ-QDRRMBO-U6CJUIV-UEAAPHR-AQWUXQG";
        };
        snowflake = {
          id = "HM7IUMD-H7ZURDJ-BJK4RXM-RZVNIGU-ANTYXX4-UHWJ7NO-2B6GA7U-KRURAAI";
        };
        snowball = {
          id = "ZH4HMPO-LTPXSUA-EBRLTNJ-KWDM6F7-KVSJUCW-KPMDJAJ-DJWJ2VF-HBQNOQQ";
        };
        pixel = {
          id = "AQUF75E-QT4IREH-MKOAKPM-YA4O24V-FKOKGF7-YJPP3KO-GBDVL2X-AY25OAN";
        };
        iceberg = {
          id = "WUI7UVY-ACH6KLW-DCLDR5F-FARC2LI-CERSNCO-B6M5OBP-IXOTFPA-5MF4DQO";
        };
        puffin = {
          id = "EJ4YQOL-TGCY3K4-ZXCCJFY-66BCWKR-ZXHQDGN-C2IHUKM-5Z6EEQM-I62J4QE";
        };
      };
    };
  };

  services.atticd = {
    enable = true;

    # Replace with absolute path to your environment file
    environmentFile = config.age.secrets.attic_env.path;

    settings = {
      listen = "[::]:3388";

      jwt = { };
      storage = {
        type = "local";
        path = "/backup/attic";
      };

      # Data chunking
      #
      # Warning: If you change any of the values here, it will be
      # difficult to reuse existing chunks for newly-uploaded NARs
      # since the cutpoints will be different. As a result, the
      # deduplication ratio will suffer for a while after the change.
      chunking = {
        # The minimum NAR size to trigger chunking
        #
        # If 0, chunking is disabled entirely for newly-uploaded NARs.
        # If 1, all NARs are chunked.
        nar-size-threshold = 64 * 1024; # 64 KiB

        # The preferred minimum size of a chunk, in bytes
        min-size = 16 * 1024; # 16 KiB

        # The preferred average size of a chunk, in bytes
        avg-size = 64 * 1024; # 64 KiB

        # The preferred maximum size of a chunk, in bytes
        max-size = 256 * 1024; # 256 KiB
      };
    };
  };

  services.openvpn.servers.oict = {
    config = ''
      config ${config.age.secrets.oictOpenvpn.path}
    '';
  };

  roles = {
    ai = {
      enable = true;
    };
    docker = {
      enable = true;
    };
    dev = {
      enable = true;
    };
    xMinimalDesktop = {
      enable = true;
    };
    twingate = {
      enable = false;
    };
    jupyter = {
      enable = false;
    };
    llm = {
      enable = true;
    };
    games = {
      enable = true;
      server = true;
    };
    prometheus = {
      enable = false;
      nut = false;
    };
    virtualisation = {
      enable = true;
    };
    mccDev = {
      enable = true;
      use_netbird = true;
    };
    zerotier = {
      enable = true;
    };
    wyoming = {
      enable = true;
    };
    gdBikeshWg = {
      enable = true;
    };
  };
}
