let
  pkgs = import ((import ../../config/lib/flake-lock.nix).fetch "nixpkgs") { system = builtins.currentSystem; };
in pkgs.callPackage ../../config/system/nixos/boot/plymouth/package.nix { }
