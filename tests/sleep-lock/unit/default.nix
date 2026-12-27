{ inputs ? (builtins.getFlake "git+file://${toString ../../..}").inputs
, system ? builtins.currentSystem
, pkgs ? import inputs.nixpkgs { inherit system; }
}:
let
  programs = (inputs.btrc.lib.buildPackage pkgs) {
    name = "sleep-lock-contracts";
    src = (import ../../lib/test-source.nix { inherit pkgs inputs; }) {
      root = ../../..;
      fileset = pkgs.lib.fileset.unions [
        ./process-probe.h
        ./bin
        ../../../config/system/nixos/sleep/btrc.toml
        ../../../config/system/nixos/sleep/Controller.btrc
        ../../../config/system/nixos/sleep/State.btrc
        ../../../config/system/nixos/sleep/bin
        ../../../config/pkgs/utils/nixosctl/lib
        ../../../config/lib/support
      ];
    };
    packages = {
      sleep-lock-tests = "tests/sleep-lock/unit/bin/state-tests";
      background-process-tests = "tests/sleep-lock/unit/bin/process-tests";
      sleep-lock = "config/system/nixos/sleep/bin/sleep-lock";
    };
  };
in pkgs.runCommand "sleep-lock-state-tests" {
  helperContracts = import ../helpers { inherit pkgs inputs; };
} ''
  ${programs}/bin/sleep-lock-tests
  ${programs}/bin/background-process-tests
  touch "$out"
''
