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
      ./btrc.toml ./btrc.lock ./Headers.btrc ./PolicyTests.btrc ./MemoryTests.btrc
      ../../../config/system/nixos/opportunistic-unlock
    ];
  };
  programs = {
    policy-tests = "tests/opportunistic-unlock/unit/PolicyTests.btrc";
    header-tests = "tests/opportunistic-unlock/unit/Headers.btrc";
    memory-tests = "tests/opportunistic-unlock/unit/MemoryTests.btrc";
    worker-contract = "config/system/nixos/opportunistic-unlock/Main.btrc";
  };
  nativeBuildInputs = [ pkgs.cryptsetup ];
  buildInputs = [ pkgs.cryptsetup ];
  postInstall = ''
  ./policy-tests
  ./memory-tests
  # Metadata uses normal classes/collections; secret storage stays native and
  # the process must remain single-threaded until each worker forks.
  if grep -q 'pthread_create' worker-contract.c; then
    echo 'unexpected runtime thread creation in the unlock coordinator' >&2
    exit 1
  fi
  grep -q 'unlockSecretErase' worker-contract.c
  # Let nm finish before grep exits on the first match under pipefail.
  nm -D worker-contract > worker-contract.symbols
  grep -Fq explicit_bzero worker-contract.symbols
  printf fixture-password > passphrase
  for format in luks1 luks2; do
    truncate -s 32M "$format.img"
    cryptsetup luksFormat --batch-mode --type "$format" --pbkdf pbkdf2 --iter-time 1 --key-file passphrase "$format.img"
    ./header-tests "$format.img" 1
  done
  truncate -s 32M argon.img
  cryptsetup luksFormat --batch-mode --type luks2 --pbkdf argon2id --pbkdf-memory 8192 --pbkdf-parallel 1 --pbkdf-force-iterations 4 --key-file passphrase argon.img
  ./header-tests argon.img 1
  truncate -s 32M alternate-cipher.img
  cryptsetup luksFormat --batch-mode --type luks1 --cipher aes-cbc-plain64 --key-size 256 --pbkdf pbkdf2 --iter-time 1 --key-file passphrase alternate-cipher.img
  ./header-tests alternate-cipher.img 1
  truncate -s 32M malformed.img
  printf 'LUKS\272\276\000\002' > malformed.img
  ./header-tests malformed.img 0
  cryptsetup luksErase --batch-mode luks2.img
  ./header-tests luks2.img 0
  '';
}
