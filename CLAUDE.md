# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

A personal NixOS flake configuration for a single host named `nixos` (KDE Plasma 6 + sway on Wayland), managed with `flake-parts`, `home-manager`, and `sops-nix` for secrets. There is no application code, build system, or test suite — "correctness" means the flake evaluates and `nixos-rebuild` succeeds.

## Commands

- `sudo nixos-rebuild switch --flake .#nixos` — build and activate the system (the normal way to apply changes).
- `sudo nixos-rebuild build --flake .#nixos` — build without activating, useful to check that a change evaluates/builds before switching.
- `sudo nixos-rebuild test --flake .#nixos` — activate without adding a boot entry (good for trying risky changes).
- `nix flake check` — evaluate the flake's outputs for basic errors.
- `nix flake update` — update all flake inputs (updates `flake.lock`); update a single input with `nix flake update <input-name>`.
- `nixos-rebuild dry-build --flake .#nixos` — cheap sanity check while iterating on module changes.
- `nix fmt` — format all `.nix` files with `nixfmt` (exposed via the flake-parts `formatter` output).
- `nix develop` — drop into a devShell with `nixd` and `nixfmt` available (defined via flake-parts `perSystem`).

There is no CI configured in this repo. Match the existing style of the file you're editing; run `nix fmt` if you want to normalize formatting, but don't reformat unrelated files as a side effect of an unrelated change.

## Secrets

Secrets live in `secrets/secrets.yaml`, encrypted with `sops` using the age key declared in `.sops.yaml` and decrypted at activation time via the age key at `/home/aditya/.config/sops/age/keys.txt` (configured in `secrets/secrets.nix`). Never write plaintext secrets into any `.nix` file; edit the encrypted file with `sops secrets/secrets.yaml`.

## Architecture

`flake.nix` is a `flake-parts` flake (`flake-parts.lib.mkFlake`). It defines:
- `perSystem` (for `x86_64-linux` only): the `formatter` output (`nixfmt`) and a `devShells.default` with `nixd`/`nixfmt`, for editing the flake itself — these have no bearing on the actual system closure.
- `flake.nixosConfigurations.nixos`: the real system, built from `configuration.nix`, plus the `home-manager` NixOS module, the `helium` browser's NixOS module, and `secrets/secrets.nix`.

Flake inputs generally pin `nixpkgs.follows = "nixpkgs"` (stable, `nixos-26.05`) so third-party flakes build against the same package set; a separate `nixpkgs-unstable` input is pulled in only as an overlay (see below) for packages that need to track unstable. `flake-parts` follows `nixpkgs` via its `nixpkgs-lib` input.

`configuration.nix` is the root NixOS module. It imports, in order: hardware config, `./system`, `./home/manager.nix`, `./services`, `./programs`, `./hardware` — then sets a handful of top-level options directly (swap device, security/PAM, user account, unfree packages, Nix settings including binary cache substituters, and a small set of `environment.systemPackages` that are mostly flake-input packages rather than nixpkgs packages).

### Module auto-import via `import-tree`

Except for `configuration.nix` itself and `home/aditya.nix`, module directories no longer have a hand-maintained `default.nix` that lists their siblings. Instead, `configuration.nix` and `home/aditya.nix` pull in each directory with `(inputs.import-tree ./some-dir)`, which recursively imports every `.nix` file under that directory as a NixOS/home-manager module (any path segment starting with `_` is skipped by `import-tree`, which is the escape hatch for a file that shouldn't be auto-imported). **This means dropping a new `.nix` file into one of these directories is enough — there is no index file to also edit.** A directory's `default.nix`, where one still exists (`services/default.nix`), is not an import list anymore; it's just an ordinary module that happens to hold settings that don't belong in their own file (e.g. `services.xserver`, SDDM, Plasma 6). `home/programs/`, `system/`, `programs/`, and `hardware/` have no `default.nix` at all now, since they had nothing but an import list.

- **`system/`** — OS-level config not tied to a specific service: `bootloader.nix` (GRUB, not systemd-boot), `networking.nix` (hostname, NetworkManager), `config.nix` (timezone `Asia/Kolkata`, `en_IN` locale, `system.stateVersion`), `overlays.nix` (nixpkgs overlays — see below).
- **`services/`** — systemd services: `cloudflared.nix`, `cups.nix`, `pipewire.nix`, plus `default.nix` for `services.xserver`, the SDDM display manager, Plasma 6, and `cloudflare-warp`/`fprintd`.
- **`programs/`** — system-wide `programs.*` toggles: `common.nix` (Firefox, `nix-ld`, sway) and `obs-studio.nix`.
- **`home/`** — home-manager config for the `aditya` user. `home/manager.nix` wires home-manager into the system (`useGlobalPkgs`, `useUserPackages`, shared modules like `helium`) and points at `home/aditya.nix`, which holds the sway window manager config, per-user packages, a pipewire noise-cancelling filter-chain snippet, and an `import-tree` pull of `home/programs/` (one file per user program: git, gh, gpg, zed, helium).
- **`hardware/`** and `hardware-configuration.nix` — hardware-specific config (the latter is machine-generated by the NixOS installer; `hardware/` holds hand-written extras like `bluetooth.nix`).
- **`modules/`** — currently empty; reserved for custom NixOS modules, not yet used.

### Overlays and package sourcing

`system/overlays.nix` applies the `claude-code` flake input's overlay (so `pkgs.claude-code` resolves) and defines an `unstable` overlay: it imports `nixpkgs-unstable` as `pkgs.unstable`, and additionally rebinds a couple of packages (currently `pear-desktop`) to their unstable versions at the top level because the stable channel's version is unusable/outdated. When a package needs a newer version than stable `nixpkgs` provides, prefer referencing `pkgs.unstable.<name>` in the relevant module rather than adding a new top-level overlay binding, unless the package is needed unqualified in many places.

Several packages come directly from flake inputs rather than nixpkgs (e.g. `inputs.pano-scrobbler`, `inputs.antigravity-nix`, `inputs.wrangler`, `inputs.helium`) and are referenced as `inputs.<name>.packages.${system}.<attr>` (or hardcoded `x86_64-linux` in a couple of spots in `configuration.nix`) — follow that pattern when adding a package that itself ships a flake.

### Editing conventions

- Adding a new service/program/system-level module: create the file anywhere under the appropriate top-level directory (`system/`, `services/`, `programs/`, `hardware/`) — `import-tree` picks it up automatically, there is no index file to edit. Don't add unrelated settings directly to `configuration.nix`.
- Adding a per-user home-manager program: create `home/programs/<name>.nix` — same auto-import, no `default.nix` to touch.
- If a file under one of these directories genuinely should *not* be auto-imported (e.g. a scratch file, a partial to be included manually), prefix a path segment with `_` (e.g. `programs/_wip/foo.nix` or `programs/_foo.nix`) — `import-tree` skips anything containing `/_`.
- `home.stateVersion` and `system.stateVersion` should not be bumped casually — they're set once per install and changing them can trigger migrations.
