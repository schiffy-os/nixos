{ pkgs, inputs }:
inputs.btrc.lib.buildPackage pkgs {
  name = "nixos-recovery-artifacts";
  src = pkgs.lib.fileset.toSource {
    root = ../../..;
    fileset = pkgs.lib.fileset.unions [
      ./btrc.toml
      ./Artifacts.btrc
      ./Mount.btrc
      ./bin/artifacts
      ../../../lib/support
    ];
  };
  package = "system/nixos/recovery/bin/artifacts";
  runtimeInputs = [ pkgs.coreutils pkgs.util-linux pkgs.sbsigntool ];
}
