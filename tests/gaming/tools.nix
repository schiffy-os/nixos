{ pkgs, inputs }:
let
  tools = import ../../config/pkgs/gaming/package.nix { inherit pkgs inputs; };
  runner = ((inputs.btrc.lib.buildPackage pkgs) {
    name = "gaming-tools-test-runner";
    src = pkgs.lib.fileset.toSource {
      root = ../..;
      fileset = pkgs.lib.fileset.unions [
        ../../config/pkgs/gaming/assettocorsa/src
        ../../config/pkgs/gaming/steam/lib
        ../../config/pkgs/gaming/wine/src
        ../../config/pkgs/gaming/lib/btrc.toml
        ../../config/pkgs/gaming/lib/ModTree.btrc
        ../../config/lib/support
        ./bin/gaming-tests
      ];
    };
    package = "tests/gaming/bin/gaming-tests";
    binName = "gaming-tests";
  }).overrideAttrs (_: {
    preBuild = "ln -s ${inputs.steam-cli} config/pkgs/gaming/steam/steam-cli";
  });
in pkgs.runCommand "gaming-tools-tests" {
  nativeBuildInputs = [ pkgs.coreutils pkgs.procps pkgs.libarchive pkgs.bash pkgs.gnugrep pkgs.util-linux ];
} ''
  export GAMING_TOOLS=${tools}/bin
  ${runner}/bin/gaming-tests steam
  ${runner}/bin/gaming-tests wine
  ${runner}/bin/gaming-tests assetto
  ${runner}/bin/gaming-tests integration
  bash ${./battlenet-session.sh} ${../../config/pkgs/gaming/battlenet/session.sh}
  mkdir -p "$out"
  touch "$out/passed"
''
