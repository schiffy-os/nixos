{ inputs ? (builtins.getFlake "git+file://${toString ../../..}").inputs
, system ? builtins.currentSystem
, pkgs ? import inputs.nixpkgs { inherit system; }
}:
let
  src = pkgs.lib.fileset.toSource {
    root = ../../..;
    fileset = pkgs.lib.fileset.unions [
      ./test-native.h
      ./bin
      ../../../config/system/nixos/sleep/helpers
    ];
  };
  wrappedHelperTests = inputs.btrc.lib.buildPackage pkgs {
    name = "sleep-helper-wrapped-tests";
    inherit src;
    package = "tests/sleep-lock/helpers/bin/helper-tests";
    binName = "helper-tests";
    buildInputs = [ pkgs.pam pkgs.libdrm ];
    env.NIX_LDFLAGS = "-Wl,--wrap=explicit_bzero,--defsym=__wrap_explicit_bzero=testWipe,--wrap=__explicit_bzero_chk,--defsym=__wrap___explicit_bzero_chk=testCheckedWipe";
  };
  helpers = inputs.btrc.lib.buildPackage pkgs {
    name = "sleep-helper-contracts";
    inherit src;
    packages = {
      prompt = "tests/sleep-lock/helpers/bin/prompt";
      authenticate = "config/system/nixos/sleep/helpers/native/bin/authenticate";
      blank = "config/system/nixos/sleep/helpers/blank/bin/blank";
    };
    buildInputs = [ pkgs.pam pkgs.libdrm ];
    postInstall = ''
      ${wrappedHelperTests}/bin/helper-tests "$out/bin/prompt"
      nm -D "$out/bin/authenticate" > authenticate.symbols
      grep -Fq explicit_bzero authenticate.symbols
      grep -Fq mlockall authenticate.symbols
      if "$out/bin/authenticate"; then exit 1; fi
    '';
  };
in helpers
