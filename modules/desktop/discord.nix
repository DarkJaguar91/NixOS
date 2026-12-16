# Discord (Electron). The Rust rewrite ("Phoenix") is in Nitro early access and
# not packaged yet; switch to it once nixpkgs has it.
#
# Discord 1.0.171 dropped the legacy ~/.config/discord/<ver>/modules lookup
# that nixpkgs' stageModules relies on ("Cannot find module
# 'discord_desktop_core'"). With the updater off it only loads modules from
# build_info.json's localModulesRoot, so point that at the bundled modules.
# The build fails on purpose once nixpkgs sets localModulesRoot itself: then
# delete the override below (keep the plain pkgs.discord).
{
  flake.modules.nixos.desktop =
    { lib, pkgs, ... }:
    {
      environment.systemPackages = [
        (pkgs.discord.override {
          unwrappedDiscord = pkgs.discord.unwrappedDiscord.overrideAttrs (old: {
            postInstall = (old.postInstall or "") + ''
              bi=$out/opt/Discord/resources/build_info.json
              if ${lib.getExe pkgs.jq} -e 'has("localModulesRoot")' "$bi" >/dev/null; then
                echo "discord.nix: nixpkgs now sets localModulesRoot; drop the override" >&2
                exit 1
              fi
              ${lib.getExe pkgs.jq} --arg m "$out/opt/Discord/modules" \
                '. + {localModulesRoot: $m}' "$bi" > build_info.json.tmp
              mv build_info.json.tmp "$bi"
            '';
          });
        })
      ];
    };
}
