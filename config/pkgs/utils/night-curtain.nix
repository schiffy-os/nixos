# night-curtain is schiffy-misc/night-curtain: OLED-safe pure-black display curtain and sleep inhibitor.
{ config, inputs, lib, pkgs, ... }:
lib.mkIf config.settings.apps.utils.nightCurtain.enable {
  environment.systemPackages = [ inputs.night-curtain.packages.${pkgs.stdenv.hostPlatform.system}.night-curtain ];
}
