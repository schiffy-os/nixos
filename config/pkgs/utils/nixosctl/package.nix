{ pkgs, lib, inputs, configPath ? "" }:
let
  secureBootKeys = import ./secure-boot-keys/package.nix { inherit pkgs inputs; };
in (inputs.btrc.lib.buildPackage pkgs) {
  name = "nixosctl";
  src = lib.fileset.toSource {
    root = ../../../..;
    fileset = lib.fileset.unions [
      ./bin
      (import ./library.nix { inherit lib; })
      ./completions
      ../../../lib/support
    ];
  };
  packages = {
    nixosctl = "config/pkgs/utils/nixosctl/bin/nixosctl";
    nixosctl-password-file = "config/pkgs/utils/nixosctl/bin/password-file";
  };
  buildInputs = [ pkgs.libxcrypt ];
  postInstall = ''
    ln -s ${secureBootKeys}/bin/nixosctl-secure-boot-keys $out/bin/nixosctl-secure-boot-keys
    install -Dm644 config/pkgs/utils/nixosctl/completions/_nixosctl $out/share/zsh/site-functions/_nixosctl
    install -Dm644 config/pkgs/utils/nixosctl/completions/nixosctl.bash $out/share/bash-completion/completions/nixosctl
    wrapProgram $out/bin/nixosctl \
      ${lib.optionalString (configPath != "") "--set NIXOS_CONFIG ${lib.escapeShellArg configPath}"} \
      --prefix PATH : ${lib.makeBinPath (with pkgs; [
        secureBootKeys
        inputs.immutability.packages.${pkgs.stdenv.hostPlatform.system}.immutability
        kdePackages.libkscreen
        kdePackages.konsole
        systemd
        power-profiles-daemon
        pulseaudio
        sbctl
        sbsigntool
        btrfs-progs
        binutils
        cryptsetup
        util-linux
        coreutils
        git
        openssh
        mkpasswd
        nix
      ])}
  '';
}
