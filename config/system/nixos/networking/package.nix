{ pkgs, inputs }:
inputs.btrc.lib.buildPackage pkgs {
  name = "trusted-connections";
  src = pkgs.lib.fileset.toSource {
    root = ../../..;
    fileset = pkgs.lib.fileset.unions [
      ./btrc.toml
      ./NetworkPrefix.btrc
      ./TrustedConnections.btrc
      ./TrustedFirewall.btrc
      ./bin
      ../../../lib/support
    ];
  };
  package = "system/nixos/networking/bin/trusted-connections";
  binName = "trusted-connections";
  runtimeInputs = [ pkgs.iproute2 pkgs.iptables pkgs.networkmanager pkgs.systemd ];
}
