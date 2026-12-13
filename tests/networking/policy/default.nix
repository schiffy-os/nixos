{ inputs ? null, system ? builtins.currentSystem }:
let
  flakeLock = import ../../../config/lib/flake-lock.nix;
  pkgs = if inputs != null then import inputs.nixpkgs { inherit system; }
    else import (flakeLock.fetch "nixpkgs") { inherit system; };
  resolvedInputs = if inputs != null then inputs else {
    btrc = flakeLock.flake "btrc";
  };
  tests = resolvedInputs.btrc.lib.buildPackage pkgs {
    name = "trusted-network-policy-tests";
    src = (import ../../lib/test-source.nix { inherit pkgs; inputs = resolvedInputs; }) {
      root = ../../..;
      fileset = pkgs.lib.fileset.unions [ ../RulesTests.btrc ../btrc.toml ../../../config/system/nixos/networking ];
    };
    programs.networking-tests = "tests/networking/RulesTests.btrc";
    postInstall = ''"$out/bin/networking-tests"'';
  };
in assert (import ../eval.nix { inherit system; }).roamingProfiles; tests
