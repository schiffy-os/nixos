# BTRVPN is btr-apps/btrvpn. This is what connects it to this configuration: the program on a machine that asks
# for it, what an erased root keeps, and the Steam shortcut with its icon.
{ config, inputs, lib, ... }:
let
  enable = config.settings.apps.utils.btrvpn.enable;
in {
  imports = [ inputs.btrvpn.nixosModules.default ];
  programs.btrvpn.enable = enable;
  settings.disk.immutability.persist.paths = lib.mkIf enable [ "${config.settings.users.admin.homeDirectory}/.config/btrvpn" ];  # where the chosen file is
  settings.apps.gaming.steam.shortcuts = lib.mkIf (enable && config.settings.apps.gaming.steam.enable) {
    # A stable path: Steam derives the app ID from it.
    BTRVPN = lib.mkDefault { exe = "/run/current-system/sw/bin/btrvpn"; icon = "${config.programs.btrvpn.icon}"; };
  };
}
