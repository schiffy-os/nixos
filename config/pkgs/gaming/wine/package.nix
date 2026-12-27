{ pkgs, inputs }:
(import ../lib/build-tools.nix { inherit pkgs inputs; }) {
  name = "wine-prefix-dpi";
  sources = [
    ./src
    ./bin/dpi
    ../lib
    ../../../lib/support
  ];
  package = "wine/bin/dpi";
  runtimeInputs = [ pkgs.coreutils pkgs.procps pkgs.kdePackages.libkscreen ]; # kscreen-doctor reports the live scale
}
