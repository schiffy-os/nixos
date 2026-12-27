{ pkgs, inputs }:
(inputs.btrc.lib.buildPackage pkgs) {
  name = "nixosctl-secure-boot-keys";
  src = pkgs.lib.fileset.toSource {
    root = ../../../../..;
    fileset = pkgs.lib.fileset.unions [
      ./.
      ../../../../lib/support
    ];
  };
  package = "config/pkgs/utils/nixosctl/secure-boot-keys/bin/keys";
  binName = "nixosctl-secure-boot-keys";
  buildInputs = [ pkgs.openssl ];
}
