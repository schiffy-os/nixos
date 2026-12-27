{ flake ? builtins.getFlake "git+file://${toString ../..}", inputs ? flake.inputs, system ? builtins.currentSystem }:
let
  pkgs = import inputs.nixpkgs { inherit system; };
  tests = (inputs.btrc.lib.buildPackage pkgs) {
    name = "recovery-mount-tests";
    src = (import ../lib/test-source.nix { inherit pkgs inputs; }) {
      root = ../..;
      fileset = pkgs.lib.fileset.unions [
        ../../config/system/nixos/recovery/btrc.toml
        ../../config/system/nixos/recovery/Mount.btrc
        ../../config/system/nixos/recovery/Artifacts.btrc
        ../../config/system/nixos/recovery/bin/mount
        ../../config/lib/support
        ./bin
      ];
    };
    packages = {
      recovery-mount-tests = "tests/recovery/bin/mount-tests";
      recovery-mount-driver = "tests/recovery/bin/driver";
      recovery-mount-command = "config/system/nixos/recovery/bin/mount";
      recovery-mount-fixture = "tests/recovery/bin/mount-fixture";
      recovery-mount-integration = "tests/recovery/bin/mount-integration";
    };
  };
in pkgs.runCommand "recovery-mount-contracts" {
  nativeBuildInputs = [ pkgs.coreutils pkgs.bash ];
} ''
  ${tests}/bin/recovery-mount-tests
  ${tests}/bin/recovery-mount-integration ${tests}/bin/recovery-mount-driver ${tests}/bin/recovery-mount-fixture
  ${tests}/bin/recovery-mount-command absent-plan --help | grep -F 'Usage: nixos-mount [target]'
  if ${tests}/bin/recovery-mount-command >invalid.log 2>&1; then
    echo "Missing recovery plan was accepted" >&2; exit 1
  fi
  grep -F 'Usage: nixos-mount [target]' invalid.log
  touch "$out"
''
