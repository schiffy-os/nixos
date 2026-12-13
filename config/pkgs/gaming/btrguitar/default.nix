{ config, inputs, lib, pkgs, ... }:
let
  enabled = config.settings.apps.gaming.btrguitar.enable;
  system = pkgs.stdenv.hostPlatform.system;
  inputAvailable = inputs ? btrguitar && inputs.btrguitar ? packages && builtins.hasAttr system inputs.btrguitar.packages && inputs.btrguitar.packages.${system} ? btrguitar;
in lib.mkIf enabled {
  settings.disk.immutability.persist.paths = [ "${config.settings.users.admin.homeDirectory}/.local/state/com.schiffy91.btrguitar" ];
  assertions = [{
    assertion = inputAvailable;
    message = "settings.apps.gaming.btrguitar.enable requires an exact BTRGuitar flake input with packages.${system}.btrguitar";
  }];
  environment.systemPackages = lib.optionals inputAvailable [ inputs.btrguitar.packages.${system}.btrguitar ];
}
