# Strix Halo APU kernel parameters.
# The old display workarounds (amdgpu.sg_display=0, abmlevel=0,
# dcdebugmask=0x600 for PSR/panel replay) were dropped once 7.3+ ran clean
# without them; add one back if flicker, white screens or freezes return.
{
  flake.modules.nixos.PX13.boot.kernelParams = [
    "iommu=pt" # passthrough for the iGPU: less DMA-mapping overhead for ROCm

    # 128 GiB unified memory: keep the BIOS VRAM carve-out at its minimum and
    # let the iGPU borrow up to 96 GiB through GTT (default is half of RAM),
    # so at least 32 GiB stays with the CPU. 96 GiB / 4 KiB pages = 25165824.
    "ttm.pages_limit=25165824"
    "ttm.page_pool_size=25165824"
  ];
}
