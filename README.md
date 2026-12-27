# nixos

Declarative NixOS and macOS (`nix-darwin`) fleet configuration managed by `nixosctl`, a native CLI and system tray written in [BTRC](https://github.com/btr-apps/btrc), backed by a declarative QEMU VM test graph.

Source: https://github.com/schiffy-os/nixos

## What is inside

- **Immutable Linux hosts with signed boot chains**: Btrfs root and home reset at boot via [`schiffy-os/immutability`](https://github.com/schiffy-os/immutability), Lanzaboote Secure Boot with self-owned PK/KEK/db keys, a built-in signed recovery UKI, TPM2 LUKS unlock, and 1Password SSH-agent `sudo`.
- **Native `nixosctl` management CLI and tray**: local updates and garbage collection, remote build-and-push deployment (`nixosctl deploy`), Wake-on-LAN and initrd unlock (`nixosctl wake`), `CLEAN` snapshot diffs, Secure Boot/TPM2/LUKS password convergence, and desktop controls for displays, audio, power profiles, caffeine, and encrypted external storage.
- **Modular first-party packages**: standalone tools consumed as flake inputs behind thin `settings.*` adapters so product development stays isolated from host configuration.
- **Split Linux and macOS pins**: Linux (`nixpkgs`, `home-manager`, `disko`, `lanzaboote`, `jovian`) and macOS (`nixpkgs-darwin`, `home-manager-darwin`, `nix-darwin`) update independently without forcing cross-platform rebuilds.
- **Declarative QEMU E2E test graph**: content-hashed qcow2 overlays in [`tests/graph.json`](tests/graph.json) covering installer ISOs, full installs, immutability resets, Secure Boot enrollment, TPM2 unlock, hibernation, and recovery.

## Hosts

| Host | System | Role | Guide |
| --- | --- | --- | --- |
| `FRACTAL-NORTH` | `x86_64-linux` | Main workstation (KDE Plasma 6 Wayland, NVIDIA, Sunshine, low-latency PipeWire) | [`BIOS.md`](config/hosts/x86_64/FRACTAL-NORTH/BIOS.md) |
| `STEAM-DECK-OLED` | `x86_64-linux` | Steam Deck OLED on Jovian-NixOS (built remotely on `FRACTAL-NORTH`) | [`README.md`](config/hosts/x86_64/STEAM-DECK-OLED/README.md), [`BIOS.md`](config/hosts/x86_64/STEAM-DECK-OLED/BIOS.md) |
| `mbp21` | `aarch64-darwin` | Apple Silicon MacBook Pro (`nix-darwin` + Home Manager) | [`README.md`](config/hosts/aarch64/mbp21/README.md) |
| `VM-DEVELOPER` | `aarch64-linux` | ARM64 KDE Wayland dev VM for BTRVM (VirtIO VirGL/Venus GPU) | [`README.md`](config/hosts/aarch64/VM-DEVELOPER/README.md) |
| `QEMU` | `x86_64-linux`, `aarch64-linux` | Declarative evaluation and VM test guests | [`x86_64`](config/hosts/x86_64/QEMU/README.md), [`aarch64`](config/hosts/aarch64/QEMU/README.md) |

Each Linux host exposes three targets:

- `Standard-Boot`: `systemd-boot` (with an efivarfs safety guard that refuses unsigned writes while Secure Boot is enforced)
- `Secure-Boot`: Lanzaboote signed unified kernel images and signed recovery image
- `Disk-Operation`: destructive `disko` layout under `diskoConfigurations`

## Connected repositories

| Input | Purpose | Adapter |
| --- | --- | --- |
| [`btr-apps/btrc`](https://github.com/btr-apps/btrc) | Compiler, stdlib, `lib.buildPackage`, `lib.vmTest`, and LSP | `flake.nix` |
| [`schiffy-os/immutability`](https://github.com/schiffy-os/immutability) | Boot-time Btrfs subvolume resets and persistence | `config/system/storage/immutability/` |
| [`btr-apps/btrdrive`](https://github.com/btr-apps/btrdrive) | Native Google Drive mount and sync client | `config/pkgs/utils/btrdrive/` |
| [`btr-apps/btrvpn`](https://github.com/btr-apps/btrvpn) | WireGuard switch and kill switch | `config/pkgs/utils/btrvpn.nix` |
| [`schiffy-gaming/deckpad`](https://github.com/schiffy-gaming/deckpad) | Steam Deck as a network controller | `config/pkgs/gaming/deckpad/` |
| [`schiffy-gaming/proton`](https://github.com/schiffy-gaming/proton) | Patched GE-Proton build for Steam/Rocksmith/Battle.net | `config/pkgs/gaming/proton/` |
| [`btr-apps/btremu`](https://github.com/btr-apps/btremu) | Multi-system emulator launcher and renderer | `config/pkgs/gaming/btremu/` |
| [`schiffy-gaming/steam-cli`](https://github.com/schiffy-gaming/steam-cli) | Steam shortcut library used by gaming tools and BTREmu | `config/pkgs/gaming/steam/` |
| [`schiffy-misc/night-curtain`](https://github.com/schiffy-misc/night-curtain) | OLED-safe pure-black display curtain and sleep inhibitor | `config/pkgs/utils/night-curtain.nix` |
| [`btr-apps/btrci`](https://github.com/btr-apps/btrci) | Signed local CI passes consumed by GitHub Actions | `.github/ci/local.json` |

## Common commands

### NixOS lifecycle (`nixosctl`)

```bash
sudo nixosctl update                           # rebuild and switch the current host
sudo nixosctl upgrade                          # refresh Linux inputs, run checks, switch, collect garbage
nixosctl deploy STEAM-DECK-OLED                # build on this host, copy closure, and switch target
nixosctl wake FRACTAL-NORTH                    # wake peer over LAN and check initrd/session state
sudo nixosctl diff --recent                    # inspect files diverged from the CLEAN snapshot
sudo nixosctl secure-boot status               # check firmware enforcement and UKI signatures
sudo nixosctl tpm2 status                      # inspect TPM2 LUKS keyslot
sudo nixosctl change-password --update-tpm2    # converge LUKS, account hash, and TPM2 slot
```

Desktop and hardware helpers: `nixosctl displays`, `nixosctl audio`, `nixosctl power`, `nixosctl caffeine`, `nixosctl network`, `nixosctl storage`, and `nixosctl sunshine`.

### macOS (`mbp21`)

```bash
nix flake update nixpkgs-darwin home-manager-darwin nix-darwin
nix build .#darwinConfigurations.mbp21.system --no-link
sudo darwin-rebuild switch --flake .#mbp21
```

On `mbp21`, `nix-update` and `nix-upgrade` wrap these commands against the flake checkout.

### Build, lint, and test

```bash
nix develop                                    # pinned btrc-build, btrcpy, btrc-lsp, nixd and native libraries
btrc-build task testkit                        # link btrc's testkit at tests/testkit (once per lock)
btrc-build task steam-package                  # link steam-cli's Steam package for the steam tools
btrc-build                                     # compile nixosctl, the VM lab, the tray and boot-evidence
btrc-build test                                # native BTRC unit and harness suites
btrc-build task lint                           # Nix/BTRC compilers + LSPs, ShellCheck, manifests, flake eval
btrc-build task checks                         # build all flake checks for the current system
btrc-build task graph                          # run the VM test graph's default set (or name nodes)
nix flake check --all-systems --no-build       # evaluate all Linux and Darwin outputs
btrci run && btrci push                        # record local passes and push
```

## Layout

```text
flake.nix               Pinned inputs and entry into config/outputs/
config/hosts/           Host entries organized as <arch>/<HOST>/default.nix
config/outputs/         Host registry, NixOS/Darwin/Home/disko/installer outputs, checks
config/system/          Shared NixOS and nix-darwin modules and option catalogs
config/pkgs/            Dev, desktop (Plasma 6), gaming, utility modules, and nixosctl BTRC source
tests/                  Declarative VM test graph, scenario specs, and unit tests
.github/ci/             Binary cache target list, check runners, lint tools, and btrci job table
```

## Further reading

- [`tests/README.md`](tests/README.md): VM graph runner, state hashing, and test tiers
- [`config/pkgs/gaming/sunshine/README.md`](config/pkgs/gaming/sunshine/README.md): Sunshine SSH login and virtual display setup
- [`config/system/nixos/sleep/README.md`](config/system/nixos/sleep/README.md): Sleep, hibernation, and Gamescope lock behavior
- [`config/pkgs/dev/agents/README.md`](config/pkgs/dev/agents/README.md): Managed agent rules and skills
