# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview
NixOS flake (nixpkgs 26.11, home-manager) for one laptop (`ace`) and several homelab hosts (`ten`, `king`, `queen`, `jack1`). Single user `gus`, system `x86_64-linux`. Secrets use agenix.

## Commands
- Evaluate/build a host locally: `nix build .#nixosConfigurations.<host>.config.system.build.toplevel` (use `nix flake check` for a quick eval check)
- Switch the laptop: `sudo nixos-rebuild switch --flake .#ace`
- Deploy to a server (builds on the target): `just deploy <host>`. Related recipes: `just test <host>` (no bootloader entry), `just deploy-local-build <host>`, `just deploy-all`, `just reboot-all`, `just update` (flake update)
- Fresh install: `just anywhere <host> <ip>`. Images: `just build-lxc <host>`, `just build-iso <host>`
- Edit a secret: `cd secrets && agenix -e <path>.age` (recipients are defined in `secrets/agenix-rules.nix`)
- There are no tests or linters. Verification means the configuration evaluates and builds.

## Architecture
**Flake wiring (`flake.nix`, `lib/`).** `lib` is `nixpkgs.lib` extended with `lib.my`. `lib/default.nix` auto-imports every `.nix` file under `lib/` and merges them, except files starting with `_`. A new file in `lib/` is picked up automatically and its attrs appear under `lib.my.*`. `lib/homelab.nix` holds the network facts (host IPs, nebula subnet/lighthouses, domains), used as `lib.my.homelab` and similar. `lib/ports.nix` holds port numbers.

**Hosts (`hosts/<name>/`).** `mkHosts` builds a `nixosConfiguration` for every directory in `hosts/`. For each host it:
- imports `hosts/<name>/default.nix`, plus every other `.nix` file in that directory (e.g. `hosts/king/blocky.nix`);
- imports ALL of `modules/` for every host.

**Modules (`modules/`).** Modules are all imported everywhere and are inert until enabled. Each is declared with `lib.my.mkModule { inherit config; } "a.b.c" "description" { ...config... }`. This creates `modules.a.b.c.enable` and wraps the body in `mkIf`. `extraOptions` and `imports` may be passed in the body. `lib.my.mkUmbrella` creates a master switch that `mkDefault`-enables all child modules in a directory (see `modules/dev`, `modules/de`, `modules/apps`). To add a feature, create a module file and enable it from a profile or host with `modules.<path>.enable = true`. There is no import list to edit.

**Profiles (`profiles/`).** Reusable bundles that hosts opt into via `imports = with profiles; [ server.shell services.ssh ]`. The `profiles` attrset comes from `mkProfiles`, which rakes the directory tree. A directory with a `default.nix` becomes a leaf. Profiles mostly set `modules.*` options. `profiles/laptop.nix` is the desktop bundle. `profiles/server/*` covers the LXC servers.

**Home Manager bridge (`modules/home.nix`).** `my.homeManager.enable` turns on HM for `gus`. Inside modules use `hm.*` (aliased to home-manager.users.gus) and `usr.*` (aliased to users.users.gus). Servers leave it off.

**Secrets.**
- `mkSecrets ./secrets` rakes `*.age` files into `secrets.<host>.<name>`. The attrset is passed to modules as the `secrets` arg. Use it as `age.secrets.x.file = secrets.ten.x`.
- Recipients are defined in `secrets/agenix-rules.nix` (user key plus host keys). Adding a secret means adding the name there, then encrypting the file.
- The agenix identity is `/etc/ssh/id_ed25519`.

**Other pieces.**
- `overlays/` is auto-loaded via `mkOverlays`. `flake.nix` `extraPackages` exposes `pkgs.unstable`, `pkgs.agenix`, and others.
- `packages/` holds local derivations.
- `config/` holds static assets (certs, niri KDL, ovpn). `configDir` is passed as a module arg.
- Networking uses a nebula overlay. `jack1` is the lighthouse and `king` routes the LAN (`modules/networking/nebula.nix`, `profiles/networking/nebula_*.nix`).
- `king` provides DNS (blocky). `queen` runs nginx as the reverse proxy.
- `ten` hosts services such as monica, admidio, and opengym.
- The `opengym` flake input is a local path (`git+file:///home/gus/Projects/openGym`), so evaluating the flake needs that checkout present.

## Gotchas
- New files must be `git add`ed before nix can see them, because flakes only read tracked files.
- Files prefixed `_` are skipped by the auto-importers.
