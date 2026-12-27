{ pkgs, inputs }:
(inputs.btrc.lib.buildPackage pkgs) {
  name = "sunshine-ssh-login";
  src = pkgs.lib.fileset.toSource {
    root = ../../../..;
    fileset = pkgs.lib.fileset.unions [
      ./btrc.toml
      ./Client.btrc
      ./native.h
      ./bin/login
      ../../../../lib/support
    ];
  };
  packages.sunshine-ssh-login = "pkgs/gaming/sunshine/ssh-login/bin/login";
  buildInputs = [ pkgs.curl pkgs.openssl ];
  runtimeInputs = [ pkgs.openssh ];
}
