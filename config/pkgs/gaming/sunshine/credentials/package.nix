{ pkgs, inputs, user, home, usernameReference, passwordReference, publicKeys ? [] }:
let
  configuration = pkgs.writeText "sunshine-credential-references.json" (builtins.toJSON {
    inherit user home usernameReference passwordReference publicKeys;
  });
in (inputs.btrc.lib.buildPackage pkgs) {
  name = "sunshine-credentials";
  src = pkgs.lib.fileset.toSource {
    root = ../../../..;
    fileset = pkgs.lib.fileset.unions [
      ./src
      ./bin/credentials
      ../../../../lib/support
    ];
  };
  packages.nixosctl-sunshine = "pkgs/gaming/sunshine/credentials/bin/credentials";
  wrapperArgs = [ "--add-flags" (toString configuration) ];
}
