{ flake ? builtins.getFlake "git+file://${toString ../../..}"
, inputs ? flake.inputs
, system ? builtins.currentSystem
}:
let
  pkgs = import inputs.nixpkgs { inherit system; };
  driver = (inputs.btrc.lib.buildPackage pkgs) {
    name = "installer-secret-test";
    src = pkgs.lib.fileset.toSource {
      root = ../../..;
      fileset = pkgs.lib.fileset.unions [
        ../../../config/pkgs/utils/nixosctl/lib
        ../../../config/pkgs/utils/nixosctl/bin/password-file
        ../../../config/lib/support
        ./bin/driver
      ];
    };
    packages = {
      installer-secret-test = "tests/nixosctl/installer-secret/bin/driver";
      nixosctl-password-file = "config/pkgs/utils/nixosctl/bin/password-file";
    };
    buildInputs = [ pkgs.libxcrypt ];
  };
  contracts = (inputs.btrc.lib.buildPackage pkgs) {
    name = "installer-secret-contracts";
    src = (import ../../lib/test-source.nix { inherit pkgs inputs; }) {
      root = ../..;
      fileset = pkgs.lib.fileset.unions [ ./bin/contracts ];
    };
    package = "nixosctl/installer-secret/bin/contracts";
    binName = "installer-secret-contracts";
    runtimeInputs = [ pkgs.socat ];
  };
in (import ../../lib/vm-test.nix { inherit pkgs inputs; }) {
  name = "installer-secret";
  nodes.machine = { ... }: {
    users.users.observer.isNormalUser = true;
    environment.systemPackages = [ driver contracts pkgs.mkpasswd ];
    virtualisation.memorySize = 1024;
  };
  scenario = ./Main.btrc;
}
