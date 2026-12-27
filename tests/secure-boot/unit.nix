{ flake ? builtins.getFlake "git+file://${toString ../..}", inputs ? flake.inputs, system ? builtins.currentSystem }:
let
  pkgs = import inputs.nixpkgs { inherit system; };
  tests = (inputs.btrc.lib.buildPackage pkgs) {
    name = "secure-boot-key-tests";
    src = (import ../lib/test-source.nix { inherit pkgs inputs; }) {
      root = ../..;
      fileset = pkgs.lib.fileset.unions [
        ../../config/pkgs/utils/nixosctl/secure-boot-keys
        ../../config/pkgs/utils/nixosctl/lib
        ../../config/lib/support
        ./btrc.toml
        ./AlarmState.btrc
        ./alarm-state.h
        ./bin
      ];
    };
    packages = {
      key-archive-tests = "tests/secure-boot/bin/archive-tests";
      key-crypto-tests = "tests/secure-boot/bin/crypto-tests";
      key-crypto-integration = "tests/secure-boot/bin/crypto-integration";
      verification-tests = "tests/secure-boot/bin/verification-tests";
    };
    buildInputs = [ pkgs.openssl ];
  };
in pkgs.runCommand "secure-boot-key-contracts" {
  nativeBuildInputs = [ pkgs.openssl ];
} ''
  ${tests}/bin/key-archive-tests
  ${tests}/bin/verification-tests
  ${tests}/bin/key-crypto-integration ${tests}/bin/key-crypto-tests
  touch "$out"
''
