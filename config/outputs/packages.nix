{ inputs, systems, installerPackages }:
let
  arm = "aarch64-linux";
  vmDeveloperImage = (systems.nixosConfigurations."VM-DEVELOPER-Standard-Boot".extendModules {
    modules = [ ../system/nixos/images/vm-disk.nix ];
  }).config.system.build.image;
in installerPackages // {
  ${arm} = installerPackages.${arm} // {
    vm-developer-image = vmDeveloperImage;
  };
}
