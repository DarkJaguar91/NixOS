# Local image generation: ComfyUI on the ROCm GPU, at http://localhost:8188.
# Add to a host with the `comfyui` module (sized for PX13's 96 GiB GTT).
#
# Models are fetched into the nix store and symlinked into
# /var/lib/comfyui/models/<dir>/ by the nixpkgs module. Anything dropped in
# there by hand is left alone.
#
# Not started at boot (it holds ~30 GB of models once loaded): run `comfy` to
# start it and open the UI, `comfy stop` to free the memory again.
{ config, ... }:
let
  owner = config.meta.owner.username;
in
{
  flake.modules.nixos.comfyui =
    { pkgs, lib, ... }:
    let
      # Comfy-Org's repackaged MOSS-Image weights, pinned to a commit so the
      # hashes stay valid. Hashes are the files' LFS sha256.
      moss = "https://huggingface.co/Comfy-Org/MOSS-Image/resolve/2929efe3cdd506c0a430bcfca70a9a8d805cc095";
      hf = dir: name: hash: {
        inherit name hash;
        url = "${moss}/${dir}/${name}";
        installPaths = dir;
      };

      comfy = pkgs.writeShellApplication {
        name = "comfy";
        runtimeInputs = [
          pkgs.systemd
          pkgs.curl
          pkgs.xdg-utils
        ];
        text = ''
          case "''${1:-start}" in
            start)
              systemctl start comfyui.service
              echo "waiting for ComfyUI..."
              until curl -sf -o /dev/null http://127.0.0.1:8188/; do
                systemctl is-active -q comfyui.service || { journalctl -u comfyui -n 20 --no-pager; exit 1; }
                sleep 1
              done
              xdg-open http://127.0.0.1:8188/ >/dev/null 2>&1 &
              ;;
            stop | restart | status) systemctl "$1" comfyui.service ;;
            log) journalctl -u comfyui -f ;;
            *) echo "usage: comfy [start|stop|restart|status|log]" >&2; exit 2 ;;
          esac
        '';
      };
    in
    {
      environment.systemPackages = [ comfy ];

      # manual only: no autostart at boot or on nixos-rebuild switch
      systemd.services.comfyui.wantedBy = lib.mkForce [ ];

      # let the owner start/stop it without a password prompt
      security.polkit.extraConfig = ''
        polkit.addRule(function(action, subject) {
          if (action.id == "org.freedesktop.systemd1.manage-units" &&
              action.lookup("unit") == "comfyui.service" &&
              subject.user == "${owner}") {
            return polkit.Result.YES;
          }
        });
      '';

      services.comfyui = {
        enable = true;
        # nixpkgs' comfyui uses CPU torch; swap in the ROCm build (cached on
        # cache.nixos.org, includes gfx1151).
        package =
          (pkgs.comfyui.override {
            python3 = pkgs.python3.override {
              # same args as nixpkgs' torchWithRocm (which can't be used here:
              # it's defined from self.torch, so it would recurse)
              packageOverrides = self: super: {
                torch = super.torch.override {
                  triton = self.triton-no-cuda;
                  rocmSupport = true;
                  cudaSupport = false;
                };
              };
            };
          }).overrideAttrs
            (old: {
              # aotriton has no working fp32 kernel on gfx1151: PyTorch still
              # picks the mem-efficient backend for fp32 attention and it dies
              # at launch with hipErrorNotSupported. ComfyUI routes large inputs
              # through a priority list with that backend ahead of math, so the
              # Qwen3.5 text encoder (fp32 attention) fails on any prompt over
              # ~100 tokens. Send fp32 attention on AMD to the math backend;
              # fp16/bf16 (the diffusion model) keep aotriton.
              patches = (old.patches or [ ]) ++ [ ./comfyui-rocm-fp32-sdpa.patch ];
            });

        # MOSS-Image (OpenMOSS, 5B DiT, Apache-2.0). These are the bf16 files,
        # about 30 GB loaded. The Comfy templates ("MOSS-Image: Text to Image")
        # default to the int8/GPTQ files meant for 16 GB cards: pick these in
        # the loader nodes instead.
        models = [
          (hf "diffusion_models" "moss_image_sft_bf16.safetensors" "sha256-+Wc42BFteLcxa1fGY9jJhZHdr6t0iPSOMJm3ZV40q28=")
          (hf "diffusion_models" "moss_image_base_bf16.safetensors" "sha256-ys0Vhyih+55XxAipIrVHUuxx/OtWazghJpknlk5itB8=")
          (hf "text_encoders" "qwen3.5_9b_bf16.safetensors" "sha256-fm6fCNWY+CnLlA5grAxpjh8cJ6R9r/1+WYzXjHi0zFM=")
          (hf "vae" "flux2-vae.safetensors" "sha256-ho/ns0PMjzoZ28/K+8PV+IiAK+P4m9gbZbNiGgZs6PM=")
          (hf "loras" "moss_image_edit_lora_rank_64_bf16.safetensors" "sha256-F6SLjGBdz/3tuSoriH0YzzFlBb6QgCcXZp+2VWCY3N8=")
        ];
      };
    };
}
