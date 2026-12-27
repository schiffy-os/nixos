{ host, lib, ... }:
let mouse = host.input.mouse; in {
  boot.blacklistedKernelModules = [ "hid_sensor_hub" ];
  # Linux 7.4 removed snd_card_free_on_error; nixpkgs' xone 0.5.8 needs v0.6.2+.
  nixpkgs.overlays = lib.mkAfter [ (final: prev: {
    linuxPackages_latest = prev.linuxPackages_latest.extend (_kfinal: kprev: {
      xone = kprev.xone.overrideAttrs (_: {
        version = "0.6.2";
        src = final.fetchFromGitHub {
          owner = "dlundqvist";
          repo = "xone";
          tag = "v0.6.2";
          hash = "sha256-rBGXDXx3PkuN+qSsl/oWJrqsdaUtoxowxe4OB6w3hFw=";
        };
      });
    });
  }) ];
  hardware = {
    xone.enable = true;              # Xbox controllers
  };
  settings.input.libinputMice = [{
    inherit (mouse) vendorId productId name;
  }];
}
