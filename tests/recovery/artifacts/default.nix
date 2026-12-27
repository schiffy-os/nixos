{ inputs ? null, system ? builtins.currentSystem }:
let
  flakeLock = import ../../../config/lib/flake-lock.nix;
  pkgs = if inputs != null then import inputs.nixpkgs { inherit system; }
    else import (flakeLock.fetch "nixpkgs") { inherit system; };
  btrc = if inputs != null then inputs.btrc else flakeLock.flake "btrc";
in btrc.lib.buildPackage pkgs {
  name = "recovery-artifact-contracts";
  src = (import ../../lib/test-source.nix { inherit pkgs; inputs.btrc = btrc; }) {
    root = ../../..;
    fileset = pkgs.lib.fileset.unions [
      ./ArtifactsTests.btrc
      ./btrc.toml
      ../../../config/system/nixos/recovery/Artifacts.btrc
      ../../../config/system/nixos/recovery/Mount.btrc
      ../../../config/system/nixos/recovery/btrc.toml
      ../../../config/lib/support
    ];
  };
  package = "tests/recovery/artifacts";
  binName = "recovery-artifact-tests";
  nativeBuildInputs = [ pkgs.coreutils pkgs.util-linux pkgs.sbsigntool pkgs.openssl ];
  postInstall = ''
    "$out/bin/recovery-artifact-tests" ${pkgs.systemd}/lib/systemd/boot/efi/systemd-boot${pkgs.stdenv.hostPlatform.efiArch}.efi ${pkgs.coreutils}/bin/install
  '';
}
