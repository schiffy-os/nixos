{ inputs ? null, system ? builtins.currentSystem }:
let
  flakeLock = import ../../../config/lib/flake-lock.nix;
  pkgs = if inputs != null then import inputs.nixpkgs { inherit system; }
    else import (flakeLock.fetch "nixpkgs") { inherit system; };
  resolvedInputs = if inputs != null then inputs else {
    btrc = flakeLock.flake "btrc";
  };
  evaluate = enabled: (import "${pkgs.path}/nixos/lib/eval-config.nix" {
    inherit system;
    specialArgs = { inputs = resolvedInputs; };
    modules = [
      ../../../config/settings.nix
      ../../../config/system/nixos/opportunistic-unlock.nix
      {
        settings.disk.encryption.opportunisticUnlock.enable = enabled;
        settings.disk.label.root = "testroot";
        system.stateVersion = "24.11";
      }
    ];
  }).config;
  enabled = evaluate true;
  disabled = evaluate false;
in
assert !enabled.services.udisks2.enable;
assert enabled.systemd.services.nixos-opportunistic-unlock.serviceConfig.Type == "exec";
assert enabled.systemd.services.nixos-opportunistic-unlock.serviceConfig.MemorySwapMax == 0;
assert builtins.elem "x-nixos.opportunistic-passphrase" enabled.boot.initrd.luks.devices.testroot.crypttabExtraOpts;
assert !(disabled.systemd.services ? nixos-opportunistic-unlock);
resolvedInputs.btrc.lib.buildPackage pkgs {
  name = "opportunistic-unlock-policy-tests";
  src = pkgs.lib.fileset.toSource {
    root = ../../..;
    fileset = pkgs.lib.fileset.unions [
      ./bin
      ../../../config/system/nixos/opportunistic-unlock
    ];
  };
  packages = {
    policy-tests = "tests/opportunistic-unlock/unit/bin/policy-tests";
    header-tests = "tests/opportunistic-unlock/unit/bin/header-tests";
    memory-tests = "tests/opportunistic-unlock/unit/bin/memory-tests";
    worker-contract = "config/system/nixos/opportunistic-unlock/bin/unlock";
  };
  nativeBuildInputs = [ pkgs.cryptsetup ];
  buildInputs = [ pkgs.cryptsetup ];
  postInstall = ''
    "$out/bin/policy-tests"
    "$out/bin/memory-tests"
    # Secret storage stays native with explicit_bzero erasure.
    nm -D "$out/bin/worker-contract" > worker-contract.symbols
    grep -Fq explicit_bzero worker-contract.symbols
    printf fixture-password > passphrase
    for format in luks1 luks2; do
      truncate -s 32M "$format.img"
      cryptsetup luksFormat --batch-mode --type "$format" --pbkdf pbkdf2 --iter-time 1 --key-file passphrase "$format.img"
      "$out/bin/header-tests" "$format.img" 1
    done
    truncate -s 32M argon.img
    cryptsetup luksFormat --batch-mode --type luks2 --pbkdf argon2id --pbkdf-memory 8192 --pbkdf-parallel 1 --pbkdf-force-iterations 4 --key-file passphrase argon.img
    "$out/bin/header-tests" argon.img 1
    truncate -s 32M alternate-cipher.img
    cryptsetup luksFormat --batch-mode --type luks1 --cipher aes-cbc-plain64 --key-size 256 --pbkdf pbkdf2 --iter-time 1 --key-file passphrase alternate-cipher.img
    "$out/bin/header-tests" alternate-cipher.img 1
    truncate -s 32M malformed.img
    printf 'LUKS\272\276\000\002' > malformed.img
    "$out/bin/header-tests" malformed.img 0
    cryptsetup luksErase --batch-mode luks2.img
    "$out/bin/header-tests" luks2.img 0
  '';
}
