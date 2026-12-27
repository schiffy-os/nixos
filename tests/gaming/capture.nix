{ pkgs, inputs }:
let program = (inputs.btrc.lib.buildPackage pkgs) {
  name = "capture-evidence-tests";
  src = (import ../lib/test-source.nix { inherit pkgs inputs; }) {
    root = ../..;
    fileset = pkgs.lib.fileset.unions [
      ./bin/capture-tests
      ../../config/pkgs/gaming/sunshine/hdr-screencast-test/btrc.toml
      ../../config/pkgs/gaming/sunshine/hdr-screencast-test/Capture.btrc
      ../../config/lib/support
    ];
  };
  package = "tests/gaming/bin/capture-tests";
  binName = "capture-tests";
};
in pkgs.runCommand "capture-evidence-check" {} ''
  ${program}/bin/capture-tests
  touch "$out"
''
