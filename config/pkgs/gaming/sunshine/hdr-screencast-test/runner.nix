{ system ? builtins.currentSystem
, inputs ? (builtins.getFlake "git+file://${toString ../../../../..}").inputs
, pkgs ? import inputs.nixpkgs { inherit system; }
}:
let probe = import ./package.nix { inherit pkgs; };
in (inputs.btrc.lib.buildPackage pkgs) {
  name = "hdr-screencast-test";
  src = pkgs.lib.fileset.toSource {
    root = ../../../..;
    fileset = pkgs.lib.fileset.unions [
      ./btrc.toml
      ./Capture.btrc
      ./bin
      ../../../../lib/support
    ];
  };
  package = "pkgs/gaming/sunshine/hdr-screencast-test/bin/hdr-screencast-test";
  runtimeInputs = [ pkgs.dbus ];
  wrapperArgs = [ "--set" "HDR_SCREENCAST_PROBE" "${probe}/bin/hdr-screencast-probe" ];
}
