# Immich photo server, public at immich.brandontalbot.com (caddy.nix).
# Photos on /media/photos; postgres on the fast pool (fileSystems entry in
# hosts/DJServer/hardware.nix).
{
  flake.modules.nixos.server =
    { config, ... }:
    {
      services.immich = {
        enable = true;
        host = "0.0.0.0";
        openFirewall = false; # 2283, LAN + netbird only (hosts/DJServer)
        mediaLocation = "/media/photos";
        # null lifts the device sandbox so ffmpeg can reach /dev/nvidia*
        # (pick NVENC under Admin > Video Transcoding)
        accelerationDevices = null;

        settings.machineLearning = {
          # bigger CLIP model than the ViT-B-32 default: better search recall,
          # still fits the 16 GB card alongside face recognition
          clip.modelName = "ViT-L-14-336__openai";
          # default 3 skips anyone in fewer than 3 photos
          facialRecognition.minFaces = 2;
        };

        # nixpkgs' ML package has no CUDA (onnxruntime would build for hours),
        # so the official CUDA image runs below instead; the server already
        # looks for ML at localhost:3003.
        machine-learning.enable = false;
      };

      virtualisation.podman.enable = true;
      # podman refuses to create missing bind-mount sources
      systemd.tmpfiles.rules = [ "d /fast/appdata/immich-ml-cache 0755 root root -" ];
      virtualisation.oci-containers.containers.immich-ml = {
        # tag follows the server version from nixpkgs so the two stay in step
        image = "ghcr.io/immich-app/immich-machine-learning:v${config.services.immich.package.version}-cuda";
        ports = [ "127.0.0.1:3003:3003" ];
        volumes = [ "/fast/appdata/immich-ml-cache:/cache" ];
        extraOptions = [ "--device=nvidia.com/gpu=all" ];
      };
    };
}
