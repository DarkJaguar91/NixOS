# Headless NVIDIA (DJServer's RTX 2000 Ada): driver, /dev/nvidia* nodes and
# container GPU access, no display server. Jellyfin NVENC and the immich CUDA
# ML container (server/) rely on it.
{
  flake.modules.nixos.nvidia =
    { config, ... }:
    {
      services.xserver.videoDrivers = [ "nvidia" ];

      hardware = {
        graphics.enable = true;
        nvidia = {
          open = true; # Ada and newer use the open kernel module
          modesetting.enable = true;
          nvidiaSettings = false; # GUI tool, useless headless
          package = config.boot.kernelPackages.nvidiaPackages.production;
        };
        # CDI specs so containers can ask for --device=nvidia.com/gpu=all
        nvidia-container-toolkit.enable = true;
      };
    };
}
