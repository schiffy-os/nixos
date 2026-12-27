{ inputs ? null, system ? builtins.currentSystem }:
let
  flakeLock = import ../../../config/lib/flake-lock.nix;
  pkgs = if inputs != null then import inputs.nixpkgs { inherit system; }
    else import (flakeLock.fetch "nixpkgs") { inherit system; };
  btrcFlake = if inputs != null then inputs.btrc else flakeLock.flake "btrc";
  resolvedInputs = { btrc = btrcFlake; };
  listener = (resolvedInputs.btrc.lib.buildPackage pkgs) {
    name = "network-test-listener";
    src = pkgs.lib.fileset.toSource { root = ./listener; fileset = ./listener; };
    binName = "network-test-listener";
  };
in (import ../../lib/vm-test.nix { inherit pkgs; inputs = resolvedInputs; }) {
  name = "trusted-network-connections";
  nodes.machine = { lib, pkgs, inputs, ... }: {
    imports = [ ../../../config/settings.nix ../../../config/system/nixos/networking.nix ];
    _module.args.inputs.btrc = btrcFlake;
    settings.networking = {
      trustedConnections = [ "11111111-1111-4111-8111-111111111111" ];
      ports.tcp = [ 8080 ];
    };
    networking = {
      useDHCP = false;
      interfaces.eth1 = {
        useDHCP = lib.mkForce false;
        ipv4.addresses = lib.mkForce [];
      };
      networkmanager.unmanaged = lib.mkForce [ "interface-name:eth0" ];
    };
    systemd.services = builtins.listToAttrs (map (port: {
      name = "http-${toString port}";
      value = {
        wantedBy = [ "multi-user.target" ];
        serviceConfig.ExecStart = "${listener}/bin/network-test-listener ${toString port}";
      };
    }) [ 8080 8081 ]);
    environment.systemPackages = [ pkgs.iptables (import ../../../config/system/nixos/networking/package.nix { inherit pkgs inputs; }) ];
  };
  nodes.client = { lib, pkgs, ... }: {
    networking.interfaces.eth1.ipv4.addresses = lib.mkForce [{ address = "10.55.1.2"; prefixLength = 24; }];
    environment.systemPackages = [ pkgs.netcat-openbsd ];
  };
  scenario = ./Main.btrc;
}
