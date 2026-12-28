# Claude Desktop: Anthropic's official Linux build (beta), repackaged from
# their apt repo's .deb. It runs as shipped inside an FHS env because the app
# looks for Cowork's VM tools at fixed paths (/usr/bin/qemu-system-x86_64,
# /usr/share/OVMF/OVMF_CODE.fd, /usr/bin/virtiofsd), which the env provides.
#
# No self-update on Linux. To bump, read the newest entry in
#   https://downloads.claude.ai/claude-desktop/apt/stable/dists/stable/main/binary-amd64/Packages
# (and binary-arm64), then update `version` and the SHA256 values below.
{ config, ... }:
let
  inherit (config.meta) owner;
in
{
  flake.modules.nixos.desktop =
    { pkgs, ... }:
    let
      version = "20.3155.2";
      debs = {
        x86_64-linux = {
          arch = "amd64";
          sha256 = "e99991bef3885b50237c0abd65259d2c501f1d4f86638efc708320f0e9dbcdd0";
        };
        aarch64-linux = {
          arch = "arm64";
          sha256 = "0f4e299dbffd9cec7bc96be3cdfdbe4f0576fa1e24559f30caa27ff7ddb3ce67";
        };
      };
      deb = debs.${pkgs.stdenv.hostPlatform.system};

      unwrapped = pkgs.stdenvNoCC.mkDerivation {
        pname = "claude-desktop-unwrapped";
        inherit version;
        src = pkgs.fetchurl {
          url = "https://downloads.claude.ai/claude-desktop/apt/stable/pool/main/c/claude-desktop/claude-desktop_${version}_${deb.arch}.deb";
          inherit (deb) sha256;
        };
        nativeBuildInputs = [ pkgs.dpkg ];
        # no setuid bits in the store; Chromium falls back to the userns sandbox
        unpackPhase = "dpkg-deb --fsys-tarfile $src | tar -x --no-same-owner --no-same-permissions";
        installPhase = ''
          mkdir -p $out
          cp -r usr/lib usr/share $out/
          # register the .mcpb / .skill MIME types (the deb does this in postinst)
          install -Dm644 $out/lib/claude-desktop/resources/linux-mime/com.anthropic.Claude.xml \
            $out/share/mime/packages/com.anthropic.Claude.xml
        '';
        dontPatchELF = true;
        dontStrip = true;
      };

      # UEFI firmware where Cowork looks for it (/usr/share/OVMF or AAVMF)
      firmware =
        let
          path = if pkgs.stdenv.hostPlatform.isAarch64 then "AAVMF/AAVMF_CODE.fd" else "OVMF/OVMF_CODE.fd";
        in
        pkgs.runCommand "claude-desktop-firmware" { } ''
          mkdir -p $out/share/${dirOf path}
          ln -s ${pkgs.OVMF.fd}/FV/${baseNameOf path} $out/share/${path}
        '';

      claude-desktop = pkgs.buildFHSEnv {
        pname = "claude-desktop";
        inherit version;

        targetPkgs =
          p: with p; [
            # Electron runtime (the deb's Depends)
            glib
            nss
            nspr
            atk
            at-spi2-atk
            at-spi2-core
            cups
            dbus
            cairo
            gtk3
            pango
            expat
            libxkbcommon
            libgbm
            libdrm
            mesa
            libGL
            vulkan-loader
            systemd # libudev
            alsa-lib
            libnotify
            libsecret
            libuuid
            pipewire # claude-native
            stdenv.cc.cc.lib # node-pty
            libx11
            libxcomposite
            libxdamage
            libxext
            libxfixes
            libxrandr
            libxtst
            libxcb
            libxshmfence
            xdg-utils
            # bundled virtiofsd
            libseccomp
            libcap_ng
            # Cowork VM
            qemu_kvm
            virtiofsd
            firmware
            # what MCP servers and Claude Code sessions launch with
            nodejs
            uv
            git
          ];

        runScript = "${unwrapped}/lib/claude-desktop/claude-desktop";

        extraInstallCommands = ''
          mkdir -p $out/share
          cp -r ${unwrapped}/share/{applications,icons,pixmaps,mime} $out/share/
        '';

        meta = {
          description = "Desktop application for Claude.ai";
          homepage = "https://claude.ai";
          license = pkgs.lib.licenses.unfree;
          mainProgram = "claude-desktop";
          platforms = builtins.attrNames debs;
        };
      };
    in
    {
      environment.systemPackages = [ claude-desktop ];

      # Cowork runs its sandbox in a KVM VM
      users.users.${owner.username}.extraGroups = [ "kvm" ];
    };
}
