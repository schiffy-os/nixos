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
    src = pkgs.lib.fileset.toSource {
      root = ../../..;
      fileset = pkgs.lib.fileset.unions [
        ../RulesTests.btrc
        ../btrc.toml
        ../../../config/system/nixos/networking/btrc.toml
        ../../../config/system/nixos/networking/NetworkPrefix.btrc
        ../../../config/system/nixos/networking/TrustedConnections.btrc
        ../../../config/system/nixos/networking/TrustedFirewall.btrc
        ../../../config/lib/support
      ];
    };
    package = "tests/networking";
    binName = "networking-tests";
    postInstall = ''"$out/bin/networking-tests"'';
  };
in assert (import ../eval.nix { inherit inputs system; }).roamingProfiles; tests
