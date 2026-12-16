# AMD graphics. Mesa's RADV is the Vulkan driver by default (AMDVLK is gone),
# RadeonSI for OpenGL, VA-API for video decode/encode.
{
  flake.modules.nixos.amd-gpu =
    { pkgs, ... }:
    {
      hardware.graphics = {
        enable = true;
        enable32Bit = true; # Steam / Wine
      };
      # amdgpu in the initrd: early KMS, flicker-free boot and LUKS prompt
      hardware.amdgpu.initrd.enable = true;
      services.xserver.videoDrivers = [ "amdgpu" ];

      environment.systemPackages = with pkgs; [
        amdgpu_top # GPU usage / clocks / VRAM monitor
        vulkan-tools # vulkaninfo
        libva-utils # vainfo
      ];
    };
}
