{ system ? builtins.currentSystem, compiler ? null }:
let
  flakeLock = import ../../config/lib/flake-lock.nix;
  pkgs = import (flakeLock.fetch (if builtins.match ".*-darwin" system != null then "nixpkgs-darwin" else "nixpkgs")) { inherit system; };
  btrcFlake = if compiler != null then compiler else flakeLock.flake "btrc";
  package = (btrcFlake.lib.buildPackageWith {
    inherit pkgs;
    inherit (btrcFlake.packages.${system}) btrcpy btrc-native-plan;
  }) {
    name = "repo-tools";
    src = pkgs.lib.fileset.toSource { root = ../../.; fileset = pkgs.lib.fileset.unions [ ./Main.btrc ./lib ./native.h ./btrc.toml ./btrc.lock ]; };
    programs.repo-tools = ".github/ci/Main.btrc";
    runtimeInputs = [ pkgs.nix pkgs.git pkgs.coreutils ];
  };
in {
  inherit package;
  shell = (import ../../config/outputs/dev-shell.nix { inherit pkgs; btrc = btrcFlake; }).overrideAttrs (old: {
    nativeBuildInputs = [ package pkgs.shellcheck pkgs.nodejs pkgs.lua5_1 pkgs.actionlint pkgs.taplo pkgs.yq-go pkgs.darkhttpd ]  # WoW and CSP run Lua 5.1
      ++ old.nativeBuildInputs;
    buildInputs = old.buildInputs
      ++ [ pkgs.libsodium pkgs.libx11 pkgs.xorgproto pkgs.sdl3 pkgs.fontconfig pkgs.freetype btrcFlake.packages.${system}.btrc-gpu ];  # headers deckpad and btrdrive bind
  });
}
