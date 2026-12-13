# Laptop power. One owner for CPU/TDP policy, picked by what the host imports:
# - Handheld Daemon (hardware/asus-hhd.nix): TDP, governor/EPP and charge
#   limit; it emulates power-profiles-daemon's D-Bus API.
# - otherwise power-profiles-daemon (noctalia's recommendedServices turns it
#   on): drives platform_profile, so on ASUS the firmware's own quiet /
#   balanced / performance PPT limits and fan curves, plus amd-pstate EPP.
# - auto-cpufreq only as a fallback if neither runs.
{
  flake.modules.nixos.laptop =
    { config, lib, ... }:
    let
      hhd = config.services.handheld-daemon.enable;
      ppd = config.services.power-profiles-daemon.enable;
      chargeLimit = 80;
    in
    {
      # hhd sets the governor/EPP itself (per power profile, next to TDP);
      # auto-cpufreq fighting it pinned the governor to "performance", which
      # makes amd-pstate reject hhd's EPP writes (EINVAL) and burns the shared
      # APU power budget on the CPU instead of the iGPU. PPD fights it the
      # same way.
      services.auto-cpufreq = lib.mkIf (!hhd && !ppd) {
        enable = true;
        settings = {
          battery = {
            governor = "powersave";
            turbo = "auto";
          };
          charger = {
            governor = "performance";
            turbo = "auto";
          };
        };
      };

      # Without hhd, hold the battery at chargeLimit ourselves. The firmware
      # forgets the threshold on reboot, and asus-wmi only adds the attribute
      # once its battery hook runs (after the power_supply uevent, so a udev
      # rule races it): wait for it. Also wanted by the sleep targets, which
      # are reached on wake, to reapply after resume.
      systemd.services.battery-charge-limit = lib.mkIf (!hhd) {
        description = "Limit battery charge to ${toString chargeLimit}%";
        wantedBy = [
          "multi-user.target"
          "suspend.target"
          "hibernate.target"
          "hybrid-sleep.target"
          "suspend-then-hibernate.target"
        ];
        after = [
          "suspend.target"
          "hibernate.target"
          "hybrid-sleep.target"
          "suspend-then-hibernate.target"
        ];
        serviceConfig.Type = "oneshot";
        script = ''
          f=/sys/class/power_supply/BAT0/charge_control_end_threshold
          for _ in $(seq 30); do
            [ -e "$f" ] && break
            sleep 1
          done
          [ -e "$f" ] || { echo "$f not found"; exit 0; }
          echo ${toString chargeLimit} > "$f"
        '';
      };

      # Jovian sets this to "Ignore" because on a Deck the Steam UI shuts down
      # on low battery; nothing does that in the desktop session.
      services.upower.criticalPowerAction = lib.mkForce "PowerOff";
    };
}
