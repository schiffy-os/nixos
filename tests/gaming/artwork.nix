{ pkgs, inputs }:
let
  artwork = import ../../config/pkgs/gaming/artwork/package.nix { inherit pkgs inputs; };
  packages = pkgs.linkFarm "gaming-artwork" (pkgs.lib.mapAttrsToList (name: assets: {
    inherit name;
    path = assets.artwork;
  }) artwork);
  tests = (inputs.btrc.lib.buildPackage pkgs) {
    name = "gaming-artwork-tests";
    src = (import ../lib/test-source.nix { inherit pkgs inputs; }) {
      root = ../.;
      fileset = pkgs.lib.fileset.unions [ ./bin/artwork-tests ];
    };
    package = "gaming/bin/artwork-tests";
    binName = "artwork-tests";
  };
in pkgs.runCommand "gaming-artwork-check" {} ''
  ${tests}/bin/artwork-tests ${packages}
  touch "$out"
''
