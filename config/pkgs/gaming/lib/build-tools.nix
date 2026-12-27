{ pkgs, inputs }:
# `preBuild` runs in the unpacked source before building: it places a package that a
# manifest names by path and that is not in this repository.
{ name, sources, package ? null, packages ? {}, buildInputs ? [], runtimeInputs ? [ pkgs.coreutils pkgs.procps ], preBuild ? "" }:
((inputs.btrc.lib.buildPackage pkgs) ({
  inherit name buildInputs runtimeInputs;
  src = pkgs.lib.fileset.toSource {
    root = ../../..;
    fileset = pkgs.lib.fileset.unions sources;
  };
} // pkgs.lib.optionalAttrs (package != null) {
  package = "pkgs/gaming/${package}";
} // pkgs.lib.optionalAttrs (packages != {}) {
  packages = pkgs.lib.mapAttrs (_: entry: "pkgs/gaming/${entry}") packages;
})).overrideAttrs (_: pkgs.lib.optionalAttrs (preBuild != "") { inherit preBuild; })
