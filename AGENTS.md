# nixos

NixOS and nix-darwin configuration for the owner's machines (FRACTAL-NORTH, STEAM-DECK-OLED, mbp21,
VM-DEVELOPER and the QEMU test guests), plus `nixosctl`, its VM lab and its tray, written in BTRC.

## Build, run, test

- `nix develop` gives the pinned btrc-build, btrcpy, btrc-lsp, nixd and native libraries.
- Once per lock: `btrc-build task testkit` and `btrc-build task steam-package`.
- `btrc-build` builds nixosctl, nixosctl-lab, nixosctl-tray and boot-evidence into `build/bin/`.
- `btrc-build test unit`, `btrc-build test harness`, `btrc-build task lint`, `btrc-build task checks`,
  `btrc-build task gaming`.
- VM scenarios run only through the graph: `btrc-build task graph run <node ...>`. Never hand-run
  `nixosctl e2e`; its source hash stays unexpanded.

## Rules

- Switching a machine (`nixos-rebuild`, `darwin-rebuild`, `nixosctl update|upgrade|deploy`) changes a
  real host. Do it only when asked.
- Hosts live in `config/hosts/<arch>/<HOST>`. Apps are switched with `settings.apps.*`; first-party
  tools are flake inputs behind thin adapters in `config/pkgs`.
- `config/pkgs/dev/agents/` holds the shared agent rules and skills that home-manager installs.
- Commits sign through 1Password (op-ssh-sign); never bypass signing.
