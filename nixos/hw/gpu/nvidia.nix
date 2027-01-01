{
  config,
  stable,
  lib,
  ...
}:
let
  cfg = config.gpus.nvidia;
in
{
  options.gpus.nvidia = {
    enable = lib.mkEnableOption "Enable nvidia gpu";
  };

  config = lib.mkIf cfg.enable {
    # No global cudaSupport: it forces local rebuilds of firefox, opencv,
    # onnxruntime, ... Enable CUDA per package instead (see roles/linux/llm.nix).
    nix.settings = {
      substituters = [ "https://cache.nixos-cuda.org" ];
      trusted-public-keys = [
        "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
      ];
    };
    # Enable OpenGL
    hardware.graphics = {
      enable = true;
      enable32Bit = true;
    };

    environment.systemPackages = [
      stable.nvtopPackages.full
      stable.cudaPackages.cudatoolkit
      stable.cudaPackages.cudnn
      stable.linuxPackages.nvidia_x11
      stable.autoAddDriverRunpath
    ];
    boot.initrd.kernelModules = [ "nvidia" ];

    # Load nvidia driver for Xorg and Wayland
    services.xserver.videoDrivers = [ "nvidia" ];
    # Nvidia Docker
    # hardware.nvidia-container-toolkit.enable = true;
    hardware.nvidia = {
      # Modesetting is required.
      modesetting.enable = true;

      # Nvidia power management. Experimental, and can cause sleep/suspend to fail.
      powerManagement.enable = false;
      # Fine-grained power management. Turns off GPU when not in use.
      # Experimental and only works on modern Nvidia GPUs (Turing or newer).
      powerManagement.finegrained = false;

      # Use the NVidia open source kernel module (not to be confused with the
      # independent third-party "nouveau" open source driver).
      # Support is limited to the Turing and later architectures. Full list of
      # supported GPUs is at:
      # https://github.com/NVIDIA/open-gpu-kernel-modules#compatible-gpus
      # Only available from driver 515.43.04+
      # Do not disable this unless your GPU is unsupported or if you have a good reason to.
      open = false;

      # Enable the Nvidia settings menu,
      # accessible via `nvidia-settings`.
      nvidiaSettings = true;

      # Optionally, you may need to select the appropriate driver version for your specific GPU.
      package = config.boot.kernelPackages.nvidiaPackages.latest;
    };
  };
}
