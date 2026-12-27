{ system ? builtins.currentSystem, compiler ? null }:
let
  flakeLock = import ../../config/lib/flake-lock.nix;
  pkgs = import (flakeLock.fetch "nixpkgs") { inherit system; };
  btrcFlake = if compiler != null then compiler else flakeLock.flake "btrc";
  programs = (btrcFlake.lib.buildPackageWith {
    inherit pkgs;
    inherit (btrcFlake.packages.${system}) btrc-build;
  }) {
    name = "ci-contract-tests";
    src = (import ../lib/test-source.nix { inherit pkgs; inputs.btrc = btrcFlake; }) {
      root = ../..;
      fileset = pkgs.lib.fileset.unions [
        ../../.github/ci/btrc.toml
        ../../.github/ci/native.h
        ../../.github/ci/lib
        ../../.github/ci/bin
        ../../config/lib/support
        ./btrc.toml
        ./ProcessProbe.btrc
        ./process-probe.h
        ./bin
      ];
    };
    packages = {
      repo-tools = ".github/ci/bin/repo-tools";
      frames-test = "tests/ci/bin/frames-test";
      pipes-test = "tests/ci/bin/pipes-test";
      native-test = "tests/ci/bin/native-test";
      publish-test = "tests/ci/bin/publish-test";
      publish-fixture = "tests/ci/bin/publish-fixture";
      shutdown-test = "tests/ci/bin/shutdown-test";
      shutdown-server = "tests/ci/bin/shutdown-server";
    };
  };
  nixd = pkgs.callPackage ../../config/pkgs/dev/nixd/package.nix {};
  inherit (btrcFlake.packages.${system}) btrc-lsp;
in pkgs.runCommand "ci-contract-check" { nativeBuildInputs = [ pkgs.coreutils ]; } ''
  ${programs}/bin/frames-test
  ${programs}/bin/pipes-test
  ${programs}/bin/shutdown-test ${programs}/bin/repo-tools ${programs}/bin/shutdown-server
  ${programs}/bin/publish-test ${programs}/bin/repo-tools ${programs}/bin/publish-fixture
  # nixd's evaluator initializes profile state, even for the empty attrset.
  # Give it writable test state instead of the sandbox's read-only /nix/var.
  export NIX_STATE_DIR="$TMPDIR/var/nix"
  ${nixd}/libexec/nixd-attrset-eval < /dev/null
  touch flake.nix
  ${programs}/bin/repo-tools nix-builtins ${nixd}/bin/nixd || {
    cat build/lint/nix-regression-server.log
    exit 1
  }
  cp -r ${./native-fixture} native-fixture
  chmod -R u+w native-fixture
  ${programs}/bin/native-test ${btrc-lsp}/bin/btrc-lsp "$PWD/native-fixture/Valid.btrc"
  touch "$out"
''
