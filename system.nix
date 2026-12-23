# What plain `nixos-rebuild` builds: it reads /etc/nixos/system.nix, and
# /etc/nixos links to this repo (base/users/owner.nix). Picks the running
# host from /etc/hostname, so one file serves every host.
let
  host = builtins.head (builtins.match "([^\n]*)\n?" (builtins.readFile /etc/hostname));
in
(import ./.).nixosConfigurations.${host}
