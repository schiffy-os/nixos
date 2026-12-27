{ inputs ? (builtins.getFlake "git+file://${toString ../../..}").inputs
, system ? builtins.currentSystem
, pkgs ? import inputs.nixpkgs { inherit system; }
}:
let
  build = inputs.btrc.lib.buildPackage pkgs;
  tools = build {
    name = "gaming-runtime-test-tools";
    src = (import ../../lib/test-source.nix { inherit pkgs inputs; }) {
      root = ../../..;
      fileset = pkgs.lib.fileset.unions [
        ../../../config/pkgs/gaming/sunshine/credentials/src
        ../../../config/pkgs/gaming/sunshine/credentials/bin/credentials
        ../../../config/pkgs/gaming/sunshine/virtual-display
        ../../../config/lib/support
        ./bin
      ];
    };
    packages = {
      contracts = "tests/gaming/runtime/bin/contracts";
      integration = "tests/gaming/runtime/bin/integration";
      login-server = "tests/gaming/runtime/bin/login-server";
      command-fixture = "tests/gaming/runtime/bin/command-fixture";
      credentials = "config/pkgs/gaming/sunshine/credentials/bin/credentials";
      virtual-display = "config/pkgs/gaming/sunshine/virtual-display/bin/virtual-display";
    };
  };
  ssh = import ../../../config/pkgs/gaming/sunshine/ssh-login/package.nix { inherit pkgs inputs; };
in pkgs.runCommand "gaming-runtime-contracts" {
  nativeBuildInputs = [ pkgs.openssl pkgs.openssh pkgs.coreutils pkgs.bash pkgs.curl ];
} ''
  ${tools}/bin/contracts
  ${tools}/bin/integration ${tools}/bin ${ssh}/bin/sunshine-ssh-login
  touch "$out"
''
