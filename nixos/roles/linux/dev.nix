{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.roles.dev;
in
{
  config = lib.mkMerge [
    (lib.mkIf cfg.enable {
      environment.systemPackages = with pkgs; [
        bash
        doctl
        postgresql
        kubectl
        nil
        go
        rustup
        cachix
        gnumake
        glibc
      ];
    })
    (lib.mkIf cfg.android {
      # programs.adb.enable = true;
      users.users.wexder.extraGroups = [
        "adbusers"
        "plugdev"
      ];
      users.groups.plugdev = { };
    })
    (lib.mkIf cfg.sshfs {
      environment.systemPackages = with pkgs; [
        sshfs
      ];

      fileSystems."/polar-bear" = {
        device = "wexder@192.168.240.19:/home/wexder";
        fsType = "sshfs";

        # No "nofail": Thunar mounts via mount(8), which hands every option to
        # mount.fuse, and it rejects nofail. noauto already keeps boot from
        # depending on the share.
        options = [
          "_netdev"
          "noauto"
          "x-systemd.automount"
          "x-systemd.idle-timeout=600"

          # GIO hides fstab mounts outside /media, /run/media and $HOME
          # unless told otherwise, so Thunar wouldn't list it.
          "x-gvfs-show"
          "x-gvfs-name=Polar%20Bear"
          "x-gvfs-icon=network-server"

          "reconnect"
          "ServerAliveInterval=15"
          "ServerAliveCountMax=3"

          "IdentityFile=/home/wexder/.ssh/AI"
          "BatchMode=yes"

          "allow_other"
          "uid=1000"
          "gid=100"
          "users"
        ];
      };

      # The mount runs as root, so root needs the host key: with BatchMode=yes
      # an unknown host key fails as "read: Connection reset by peer".
      programs.ssh.knownHosts.polar-bear = {
        hostNames = [ "192.168.240.19" ];
        publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKwrp2vPGHZIjQJHLtQkMit+pEkXSbCark71u/1BxF89";
      };
    })
  ];
}
