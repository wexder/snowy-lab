{
  config,
  pkgs,
  lib,
  ...
}:
let
  cfg = config.roles.razer;
in
{
  options.roles.razer = {
    enable = lib.mkEnableOption "Enable dev tools";
  };

  config = lib.mkIf cfg.enable {
    hardware.openrazer = {
      enable = true;
      # openrazer copies its .ko files by hand instead of `make modules_install`,
      # so the kmodigest .ko.cer certs the module aggregator expects are never
      # produced. Sign after fixup so stripping doesn't drop the signature.
      packages.kernel = config.boot.kernelPackages.openrazer.overrideAttrs (old: {
        postFixup = (old.postFixup or "") + ''
          for ko in $out/lib/modules/*/kernel/drivers/hid/*.ko; do
            ${lib.getExe pkgs.buildPackages.kmodigest} "$ko"
          done
        '';
      });
      users = [
        "wexder"
      ];
      batteryNotifier = {
        percentage = 15;
        frequency = 3600;
        enable = true;
      };
    };
    environment.systemPackages = [
      pkgs.polychromatic
    ];
  };
}
