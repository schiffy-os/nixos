{
  inputs = {
    nixpkgs-darwin = { url = "github:NixOS/nixpkgs/nixpkgs-unstable"; };
    home-manager-darwin = { url = "github:nix-community/home-manager"; inputs.nixpkgs.follows = "nixpkgs-darwin"; };
    nix-darwin = { url = "github:nix-darwin/nix-darwin/master"; inputs.nixpkgs.follows = "nixpkgs-darwin"; };
    nixpkgs = { url = "github:NixOS/nixpkgs/nixos-unstable"; };
    home-manager = { url = "github:nix-community/home-manager"; inputs.nixpkgs.follows = "nixpkgs"; };
    plasma-manager = { url = "github:nix-community/plasma-manager"; inputs.nixpkgs.follows = "nixpkgs"; inputs.home-manager.follows = "home-manager"; };
    disko = { url = "github:nix-community/disko"; inputs.nixpkgs.follows = "nixpkgs"; };
    lanzaboote = { url = "github:nix-community/lanzaboote"; inputs.nixpkgs.follows = "nixpkgs"; };
    jovian = { url = "github:Jovian-Experiments/Jovian-NixOS"; inputs.nixpkgs.follows = "nixpkgs"; };
    btrc = { url = "github:btr-apps/btrc"; };  # its own nixpkgs: cross-platform toolchain cached on Linux and Darwin
    btrc-v1 = { url = "github:btr-apps/btrc/69c3222b4d435fac018a6f2d886ef85053c174b9"; };  # pinned v1 compiler for paused btr-apps repos not yet on btrc-next
    steam-cli-v1 = { url = "github:schiffy-gaming/steam-cli/b3e3d778a316470eddbac67665658a8e75bd36cc"; inputs.btrc.follows = "btrc-v1"; };
    nixpkgs-btremu = { url = "github:NixOS/nixpkgs/38ecf12a383071a988ae94e929e06447d74a34e4"; };  # FFmpeg 8 nixpkgs for paused btremu emulators
    btrci = { url = "github:btr-apps/btrci"; inputs.btrc.follows = "btrc-v1"; };
    steam-cli = { url = "github:schiffy-gaming/steam-cli"; inputs.nixpkgs.follows = "nixpkgs"; inputs.btrc.follows = "btrc"; };  # the Steam BTRC package the steam tools depend on
    deckpad = { url = "github:schiffy-gaming/deckpad"; inputs.nixpkgs.follows = "nixpkgs"; inputs.btrc.follows = "btrc"; };
    btrvpn = { url = "github:btr-apps/btrvpn"; inputs.nixpkgs.follows = "nixpkgs"; inputs.btrc.follows = "btrc-v1"; };
    btrdrive = { url = "github:btr-apps/btrdrive"; inputs.nixpkgs.follows = "nixpkgs"; inputs.btrc.follows = "btrc-v1"; };
    immutability = { url = "github:schiffy-os/immutability"; inputs.nixpkgs.follows = "nixpkgs"; inputs.btrc.follows = "btrc"; };
    proton = { url = "github:schiffy-gaming/proton"; inputs.btrc.follows = "btrc"; };  # its own nixpkgs: a package-set update here must not rebuild Wine
    btremu = { url = "github:btr-apps/btremu"; inputs.nixpkgs.follows = "nixpkgs-btremu"; inputs.btrc.follows = "btrc-v1"; inputs.steam-cli.follows = "steam-cli-v1"; };  # isolated nixpkgs: package-set updates here must not rebuild or break local emulators
    night-curtain = { url = "github:schiffy-misc/night-curtain"; inputs.btrc.follows = "btrc"; };
    logitech-trueforce = { url = "github:mescon/logitech-trueforce-linux-driver"; inputs.nixpkgs.follows = "nixpkgs"; };
  };
  outputs = inputs@{ self, ... }: import ./config/outputs { inherit inputs self; };
}
