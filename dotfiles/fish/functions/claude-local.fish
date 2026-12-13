# Claude Code on the local gpt-oss-120b (llama-server, see
# modules/nixos/ai/llama-cpp.nix). Plain `claude` stays on Anthropic.
function claude-local --description 'Claude Code on the local llama.cpp model'
    if not curl -sf -o /dev/null http://127.0.0.1:8080/health
        echo "llama-cpp isn't running: sudo systemctl start llama-cpp" >&2
        return 1
    end
    ANTHROPIC_BASE_URL=http://127.0.0.1:8080 \
    ANTHROPIC_AUTH_TOKEN=local \
    ANTHROPIC_MODEL=gpt-oss \
    ANTHROPIC_DEFAULT_HAIKU_MODEL=gpt-oss \
    ANTHROPIC_DEFAULT_SONNET_MODEL=gpt-oss \
    ANTHROPIC_DEFAULT_OPUS_MODEL=gpt-oss \
    CLAUDE_CODE_MAX_CONTEXT_TOKENS=131072 \
        claude $argv
end
