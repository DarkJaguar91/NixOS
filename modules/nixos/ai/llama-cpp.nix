# Local LLM: llama.cpp's llama-server on the Vulkan backend (RADV), which on
# Strix Halo (gfx1151) is as fast as ROCm for generation and far less fragile.
# Serves an OpenAI-compatible API plus a web chat UI on http://127.0.0.1:8080.
#
# Model: gpt-oss-120b (MoE, ~5B active params, MXFP4 ~63 GB). On a
# bandwidth-bound APU an MoE model is the way to use the memory: a dense 70B
# fits too but crawls. Needs the GTT limit raised past the kernel default
# (the host sets ttm.pages_limit to 96 GiB).
#
# Not started at boot: it pins ~65 GB while running. `sudo systemctl start
# llama-cpp`; the first start downloads the model from Hugging Face into
# /var/cache/llama-cpp (63 GB, takes a while; `journalctl -fu llama-cpp`).
{
  flake.modules.nixos.local-llm =
    { lib, pkgs, ... }:
    {
      services.llama-cpp = {
        enable = true;
        package = pkgs.llama-cpp-vulkan;
        settings = {
          hf-repo = "ggml-org/gpt-oss-120b-GGUF";
          # every layer on the GPU; with unified memory, mmap only adds a
          # second (page cache) copy of the weights (this replaced --no-mmap)
          n-gpu-layers = 999;
          load-mode = "none";
          flash-attn = "on";
          # gpt-oss's full 128k: Claude Code's system prompt alone is tens of
          # thousands of tokens
          ctx-size = 131072;
          # OpenAI's recommended sampling for gpt-oss (its harmony chat
          # template comes from the GGUF; --jinja is on by default)
          temp = 1.0;
          top-p = 1.0;
          top-k = 0;
        };
      };

      systemd.services.llama-cpp = {
        wantedBy = lib.mkForce [ ];
        # Mesa otherwise tries $HOME/.cache (read-only /) and recompiles
        # every Vulkan shader on each start
        environment.MESA_SHADER_CACHE_DIR = "/var/cache/llama-cpp/mesa";
        serviceConfig = {
          # DynamicUser isn't in these, and without the render node Vulkan
          # silently falls back to the CPU
          SupplementaryGroups = [
            "render"
            "video"
          ];
          # the default 5 min backoff is long when iterating on settings
          RestartSec = lib.mkForce 10;
        };
      };

      # `claude-local`: Claude Code pointed at this server
      dots.files.".config/fish/functions/claude-local.fish" = "fish/functions/claude-local.fish";

      # CLI tools (llama-cli, llama-bench) for poking at models directly
      environment.systemPackages = [ pkgs.llama-cpp-vulkan ];
    };
}
