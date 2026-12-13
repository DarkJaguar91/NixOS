# ASUS laptops on the Ryzen AI Max "Strix Halo" APU (ROG Flow Z13, ProArt
# PX13): display/GPU quirks. Strix Halo is 16C/32T but a single memory-bound
# APU; hosts inherit the base default local.build.maxJobs=8, which keeps the
# machine responsive during rebuilds.
# Power is per host: the Z13 hands TDP/fans to Handheld Daemon
# (hardware/asus-hhd.nix); the PX13, which hhd doesn't recognise, uses
# power-profiles-daemon on ASUS's firmware profiles (laptop/power.nix).
{
  flake.modules.nixos.asus-strix-halo = {
    boot.kernelParams = [
      "amdgpu.sg_display=0"
      "amdgpu.abmlevel=0"
      "amdgpu.dcdebugmask=0x600"
      "amdgpu.cwsr_enable=0"
      "iommu=pt"
    ];
    boot.kernelModules = [ "kvm-amd" ];
    hardware.cpu.amd.updateMicrocode = true;

    # GPU clocks are toggled by amdgpu-gamemode-perf
    programs.gamemode.settings.general = {
      softrealtime = "auto";
      renice = 10;
    };
  };
}
