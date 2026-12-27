{ config, lib, pkgs, ... }:
lib.mkIf config.settings.apps.utils.desktop.enable {
  # nixpkgs' hid-parser 0.1.0 pins flit_core <4 while nixpkgs ships flit-core 4.2.0.
  nixpkgs.overlays = lib.mkAfter [ (_: prev: {
    solaar = prev.solaar.override {
      python3Packages = prev.python3Packages.overrideScope (_: pprev: {
        hid-parser = pprev.hid-parser.overridePythonAttrs (old: {
          postPatch = (old.postPatch or "") + ''
            substituteInPlace pyproject.toml --replace-fail "flit_core >=3.2,<4" "flit_core >=3.2"
          '';
        });
      });
    };
  }) ];
  environment.systemPackages = with pkgs; [
    (mpv.override { youtubeSupport = false; })
    solaar
    discord
  ];
  programs.openvpn3.enable = true;
  hardware.logitech.wireless.enable = true;
  services.resolved.enable = true;
}
