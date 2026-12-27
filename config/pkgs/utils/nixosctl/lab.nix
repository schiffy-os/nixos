# The VM lab: `vm`, `e2e` and `graph`, which `nixosctl` hands to this program. A checkout builds its own
# beside build/bin/nixosctl; this is the installed one, for a machine that runs the scenario graph.
{ pkgs, lib, inputs }:
(inputs.btrc.lib.buildPackage pkgs) {
  name = "nixosctl-lab";
  src = lib.fileset.toSource {
    root = ../../../..;
    fileset = lib.fileset.unions [
      ./lib
      ../../../lib/support
    ];
  };
  package = "config/pkgs/utils/nixosctl/lib/simulator/bin/lab";
  binName = "nixosctl-lab";
  buildInputs = [ pkgs.libxcrypt ];
}
