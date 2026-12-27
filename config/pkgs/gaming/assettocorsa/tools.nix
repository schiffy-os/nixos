{ pkgs, inputs }:
(import ../lib/build-tools.nix { inherit pkgs inputs; }) {
  name = "assetto-tools";
  sources = [
    ./src
    ./bin/assetto
    ../lib
    ../steam/lib
    ../wine/src
    ../../../lib/support
  ];
  packages.assetto = "assettocorsa/bin/assetto";
  runtimeInputs = [ pkgs.coreutils pkgs.procps pkgs.libarchive ];
}
