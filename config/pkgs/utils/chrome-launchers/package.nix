{ pkgs, inputs }:
(inputs.btrc.lib.buildPackage pkgs) {
  name = "chrome-launchers";
  src = pkgs.lib.fileset.toSource {
    root = ./.;
    fileset = pkgs.lib.fileset.unions [
      ./btrc.toml
      ./DesktopEntry.btrc
      ./Launchers.btrc
      ./Main.btrc
    ];
  };
  package = ".";
}
