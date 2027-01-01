{ ... }:
{
  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;
  hardware.bluetooth.settings = {
    General = {
      # LE Audio (BAP/LC3) needs the experimental ISO socket support.
      # Experimental = true;
      # KernelExperimental = true;
    };
    GATT = {
      Cache = "no";
      Channels = 1;
    };
  };
}
