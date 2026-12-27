{ pkgs, inputs }:
inputs.btrc.lib.buildPackage pkgs {
  name = "nixos-opportunistic-unlock";
  src = pkgs.lib.fileset.toSource {
    root = ./.;
    fileset = pkgs.lib.fileset.unions [
      ./btrc.toml
      ./Devices.btrc
      ./LuksVolume.btrc
      ./Secrets.btrc
      ./Worker.btrc
      ./handoff.h
      ./native.h
      ./bin/unlock
    ];
  };
  package = "bin/unlock";
  buildInputs = [ pkgs.cryptsetup ];
}
