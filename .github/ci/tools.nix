{ system ? builtins.currentSystem, compiler ? null, steamCli ? null }:
let
  flakeLock = import ../../config/lib/flake-lock.nix;
  pkgs = import (flakeLock.fetch (if builtins.match ".*-darwin" system != null then "nixpkgs-darwin" else "nixpkgs")) { inherit system; };
  btrcFlake = if compiler != null then compiler else flakeLock.flake "btrc";
  steamCliPath = if steamCli != null then steamCli else flakeLock.fetch "steam-cli";
  package = (btrcFlake.lib.buildPackageWith {
    inherit pkgs;
    inherit (btrcFlake.packages.${system}) btrc-build;
  }) {
    name = "repo-tools";
    src = pkgs.lib.fileset.toSource {
      root = ../../.;
      fileset = pkgs.lib.fileset.unions [
        ./btrc.toml
        ./native.h
        ./lib
        ./bin
        ../../config/lib/support
      ];
    };
    package = ".github/ci/bin/repo-tools";
    binName = "repo-tools";
    runtimeInputs = [ pkgs.nix pkgs.git pkgs.coreutils ];
  };
in {
  inherit package;
  shell = (import ../../config/outputs/dev-shell.nix { inherit pkgs; btrc = btrcFlake; }).overrideAttrs (old: {
    BTRC_TESTKIT = "${btrcFlake.lib.testkit}";
    BTRC_STEAM_CLI = "${steamCliPath}";
    nativeBuildInputs = [ package pkgs.shellcheck pkgs.nodejs pkgs.lua5_1 pkgs.actionlint pkgs.taplo pkgs.yq-go pkgs.darkhttpd ] # WoW and CSP run Lua 5.1
      ++ old.nativeBuildInputs;
  });
}
