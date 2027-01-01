# Aspect: desktop — Claude Desktop, Anthropic's official Linux beta (.deb).
#
# Runs in an FHS environment: it expects QEMU and UEFI firmware at Debian paths,
# and downloads a prebuilt Claude Code that needs a normal /lib64.
#
# To update, take the newest Version and SHA256 from
# https://downloads.claude.ai/claude-desktop/apt/stable/dists/stable/main/binary-amd64/Packages
{
  flake.modules.nixos.desktop =
    { pkgs, lib, ... }:
    let
      version = "20.12914.0";

      unwrapped = pkgs.stdenvNoCC.mkDerivation {
        pname = "claude-desktop-unwrapped";
        inherit version;

        src = pkgs.fetchurl {
          url = "https://downloads.claude.ai/claude-desktop/apt/stable/pool/main/c/claude-desktop/claude-desktop_${version}_amd64.deb";
          sha256 = "eba23f1f2c15e93b358158a7f6a74507b865f77c7aabdd56d8d7aecab01f06ba";
        };

        nativeBuildInputs = [ pkgs.dpkg ];
        # fsys-tarfile, because plain extraction fails on the setuid chrome-sandbox.
        unpackPhase = "dpkg-deb --fsys-tarfile $src | tar -x --no-same-permissions --no-same-owner";
        dontBuild = true;
        dontFixup = true; # leave Anthropic's binaries untouched

        installPhase = ''
          mkdir -p $out
          cp -r usr/lib usr/share $out/
          install -Dm644 usr/lib/claude-desktop/resources/linux-mime/com.anthropic.Claude.xml \
            -t $out/share/mime/packages
        '';
      };

      # Cowork looks for the firmware where Debian puts it.
      firmware = pkgs.runCommand "ovmf-debian-paths" { } ''
        mkdir -p $out/share/OVMF
        ln -s ${pkgs.OVMF.fd}/FV/OVMF_CODE.fd $out/share/OVMF/OVMF_CODE_4M.fd
        ln -s ${pkgs.OVMF.fd}/FV/OVMF_VARS.fd $out/share/OVMF/OVMF_VARS_4M.fd
      '';

      claude-desktop = pkgs.buildFHSEnv {
        pname = "claude-desktop";
        inherit version;
        # The flag makes it encrypt secrets with GNOME Keyring; it only does that by
        # itself on desktops it recognises, and Umbriel is not one of them.
        runScript = "${unwrapped}/lib/claude-desktop/claude-desktop --password-store=gnome-libsecret";
        dieWithParent = false; # keep running after the launcher that started it exits

        targetPkgs =
          p: with p; [
            # Electron
            alsa-lib
            at-spi2-core
            cairo
            cups
            dbus
            expat
            glib
            gtk3
            libappindicator
            libdrm
            libgbm
            libGL
            libnotify
            libsecret
            libuuid
            libxkbcommon
            nspr
            nss
            pango
            pipewire
            systemdLibs
            vulkan-loader
            libx11
            libxcb
            libxcomposite
            libxdamage
            libxext
            libxfixes
            libxrandr
            libxtst

            # Claude Code
            bubblewrap
            git
            openssh
            socat
            xdg-utils

            # Cowork's virtual machine
            firmware
            libcap_ng
            libseccomp
            qemu_kvm
          ];

        extraInstallCommands = ''
          mkdir -p $out/share
          ln -s ${unwrapped}/share/{applications,icons,mime,pixmaps} $out/share/
        '';

        meta = {
          description = "Desktop application for Claude";
          homepage = "https://claude.com/download";
          license = lib.licenses.unfree;
          platforms = [ "x86_64-linux" ];
          sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
          mainProgram = "claude-desktop";
        };
      };
    in
    {
      environment.systemPackages = [ claude-desktop ];

      # Cowork talks to its virtual machine over vsock.
      boot.kernelModules = [ "vhost_vsock" ];
    };
}
