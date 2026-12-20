# NVIDIA graphics.
{
  flake.modules.nixos.gpu-nvidia =
    { lib, ... }:
    {
      services.xserver.videoDrivers = [ "nvidia" ];

      hardware.nvidia = {
        modesetting.enable = true;
        powerManagement.enable = true;
        powerManagement.finegrained = false;

        # Current NVIDIA releases no longer support Maxwell, Pascal, or Volta,
        # while modern GPUs prefer the open kernel modules. Override these in
        # the host for older cards.
        branch = lib.mkDefault "stable";
        open = lib.mkDefault true;

        nvidiaSettings = true;
      };
    };
}
