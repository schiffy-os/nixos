{ pkgs, inputs, plymouth ? pkgs.plymouth }:
let
  build = inputs.btrc.lib.buildPackage pkgs;
  blank = build {
    name = "sleep-lock-blank";
    src = pkgs.lib.fileset.toSource {
      root = ./helpers;
      fileset = pkgs.lib.fileset.unions [
        ./helpers/btrc.toml
        ./helpers/LockedConsole.btrc
        ./helpers/posix.h
        ./helpers/blank
      ];
    };
    package = "blank/bin/blank";
    binName = "sleep-lock-blank";
    buildInputs = [ pkgs.libdrm ];
  };
  native = build {
    name = "sleep-lock-native";
    src = pkgs.lib.fileset.toSource {
      root = ./helpers;
      fileset = pkgs.lib.fileset.unions [
        ./helpers/btrc.toml
        ./helpers/LockedConsole.btrc
        ./helpers/posix.h
        ./helpers/native
      ];
    };
    package = "native/bin/authenticate";
    binName = "sleep-lock-native";
    buildInputs = [ pkgs.pam ];
    wrapperArgs = [ "--add-flags" "${plymouth}/bin/plymouth" ];
  };
in { inherit blank native; }
