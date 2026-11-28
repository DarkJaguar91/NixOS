# Immich photo server.
{
  flake.modules.nixos.server =
    { config, lib, ... }:
    let
      nvidia = lib.elem "nvidia" config.services.xserver.videoDrivers;
    in
    lib.mkMerge [
      {
        services.immich = {
          enable = true;
          host = "0.0.0.0";
          openFirewall = false; # 2283, opened on LAN + netbird only (hosts/dj-server.nix)
          mediaLocation = "/media/photos";
          # null lifts the systemd device sandbox so ffmpeg can reach the
          # /dev/nvidia* nodes (select NVENC under Admin > Video Transcoding)
          accelerationDevices = null;

          settings = {
            machineLearning = {
              # bigger CLIP model than the ViT-B-32 default — meaningfully
              # better "search by description" recall, still comfortably
              # fits the RTX 2000 Ada's 16GB alongside face recognition
              clip.modelName = "ViT-L-14-336__openai";
              # default (3) skips suggesting anyone who appears in fewer
              # than 3 photos as a person; 2 catches more real people
              # without auto-suggesting on a single stray face match
              facialRecognition.minFaces = 2;
            };
          };
        };

        # Postgres lives on the fast pool: the fast/immich-pg dataset
        # (mountpoint=legacy) is mounted at /var/lib/postgresql via the
        # fileSystems entry in the DJServer host config.
      }

      (lib.mkIf nvidia {
        # nixpkgs builds immich-machine-learning without CUDA (onnxruntime
        # would compile from source for hours), so run the official CUDA image
        # instead. The server already looks for ML at http://localhost:3003.
        services.immich.machine-learning.enable = false;

        virtualisation.podman.enable = true;

        # podman refuses to create missing bind-mount sources
        systemd.tmpfiles.rules = [ "d /fast/appdata/immich-ml-cache 0755 root root -" ];

        virtualisation.oci-containers.containers.immich-ml = {
          # tag tracks the server version from nixpkgs so the two stay in sync
          image = "ghcr.io/immich-app/immich-machine-learning:v${config.services.immich.package.version}-cuda";
          ports = [ "127.0.0.1:3003:3003" ];
          volumes = [ "/fast/appdata/immich-ml-cache:/cache" ];
          extraOptions = [ "--device=nvidia.com/gpu=all" ];
        };
      })
    ];
}
