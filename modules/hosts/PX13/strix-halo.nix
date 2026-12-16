# Strix Halo APU quirks (carried over from the previous config).
# The display workarounds are commented out to test whether 7.3 still needs
# them: re-enable one if flicker, white screens or freezes come back.
{
  flake.modules.nixos.PX13.boot.kernelParams = [
    # "amdgpu.sg_display=0" # scatter/gather display: flicker/white screens on APUs
    # "amdgpu.abmlevel=0" # no adaptive backlight: it shifts colours on the OLED
    # "amdgpu.dcdebugmask=0x600" # disable PSR / panel replay: flicker and freezes
    "iommu=pt"

    # 128 GiB unified memory: keep the BIOS VRAM carve-out at its minimum and
    # let the iGPU borrow up to 96 GiB through GTT (default is half of RAM),
    # so at least 32 GiB stays with the CPU. 96 GiB / 4 KiB pages = 25165824.
    "ttm.pages_limit=25165824"
    "ttm.page_pool_size=25165824"
  ];
}
