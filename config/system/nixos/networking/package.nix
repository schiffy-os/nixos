{ pkgs, inputs }:
inputs.btrc.lib.buildPackage pkgs {
  name = "trusted-connections";
  src = pkgs.lib.fileset.toSource {
    root = ../../..;
    fileset = pkgs.lib.fileset.unions [
      ./btrc.toml
      ./Main.btrc
      ./NetworkPrefix.btrc
      ./TrustedConnections.btrc
      ./TrustedFirewall.btrc
      ../../../lib/support
    ];
  };
  package = "system/nixos/networking";
  runtimeInputs = [ pkgs.iproute2 pkgs.iptables pkgs.networkmanager pkgs.systemd ];
}
