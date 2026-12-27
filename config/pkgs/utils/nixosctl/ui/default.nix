{ pkgs, config, lib, inputs, ... }:
let
  nixosctlBin = import ../package.nix {
    inherit pkgs lib inputs;
    inherit (config.settings.apps.utils.nixosctl) configPath;
  };
  nixosctlTrayBin = (inputs.btrc.lib.buildPackage pkgs) {
    name = "nixosctl-tray";
    src = lib.fileset.toSource {
      root = ../../../../..;
      fileset = lib.fileset.unions [
        ./btrc.toml
        ./Main.btrc
        ./StatusNotifier.btrc
        (import ../library.nix { inherit lib; })
        ../../../../lib/support
      ];
    };
    package = "config/pkgs/utils/nixosctl/ui";
    binName = "nixosctl-tray";
    buildInputs = [ pkgs.libxcrypt ];
    postInstall = ''
      install -Dm644 ${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake.svg \
        $out/share/icons/hicolor/scalable/apps/nixosctl-tray.svg
      install -Dm644 ${pkgs.nixos-icons}/share/icons/hicolor/256x256/apps/nix-snowflake.png \
        $out/share/icons/hicolor/256x256/apps/nixosctl-tray.png
      wrapProgram "$out/bin/nixosctl-tray" \
        --set NIXOSCTL_TRAY_ICON "$out/share/icons/hicolor/256x256/apps/nixosctl-tray.png" \
        --prefix PATH : /run/wrappers/bin:${nixosctlBin}/bin:/run/current-system/sw/bin:${lib.makeBinPath (with pkgs; [
          kdePackages.konsole
          xdg-utils
          systemd
          power-profiles-daemon
        ])}
    '';
  };
in
lib.mkIf (config.settings.apps.utils.nixosctl.enable
          && config.settings.desktop.enable) {
  users.users.${config.settings.users.admin.username}.packages = [ nixosctlTrayBin ];
  systemd.user.services.nixos-caffeine = lib.mkIf config.settings.apps.utils.nixosctl.caffeine.enable {
    description = "Keep the session idle-inhibited by default";
    wantedBy = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    unitConfig.ConditionUser = config.settings.users.admin.username;
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "/run/current-system/sw/bin/nixosctl caffeine enable";
      ExecStop = "/run/current-system/sw/bin/nixosctl caffeine disable";
    };
  };
  systemd.user.services.nixosctl-tray = {
    description = "NixOS management system tray";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    unitConfig.ConditionUser = config.settings.users.admin.username;
    environment.NIXOSCTL_TRAY_MENU = toString ((pkgs.formats.json {}).generate "nixosctl-tray-menu.json" config.settings.apps.utils.nixosctl.tray.menu);
    environment.NIXOSCTL_TRAY_STATUS = toString ((pkgs.formats.json {}).generate "nixosctl-tray-status.json" config.settings.apps.utils.nixosctl.tray.status);
    serviceConfig = {
      ExecStart = "${nixosctlTrayBin}/bin/nixosctl-tray";
      Restart = "on-failure";
      RestartSec = 3;
    };
  };
}
