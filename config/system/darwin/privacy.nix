{ config, lib, pkgs, ... }:
# Privacy & Security grants are declared in settings.macos.permissions.apps. On activation, any grant in an
# enforced service that the declaration does not list is reset with tccutil. macOS cannot grant consent from
# configuration, and tccutil cannot reset an app that is no longer installed or a bare executable path: those
# are printed so they can be removed once in System Settings.
let
  permissions = config.settings.macos.permissions;
  services = {
    fullDiskAccess = [ "SystemPolicyAllFiles" ];
    deviceControlAndDataAccess = [ "Accessibility" "PostEvent" ];
    screenAndSystemAudioRecording = [ "ScreenCapture" "AudioCapture" ];
    remoteDesktop = [ "RemoteDesktop" ];
    inputMonitoring = [ "ListenEvent" ];
    developerTools = [ "DeveloperTool" ];
    microphone = [ "Microphone" ];
    camera = [ "Camera" ];
  };
  grants = lib.concatLists (lib.mapAttrsToList (_: app:
    lib.concatMap (category: map (service: "${service} ${app.bundleId}") (services.${category} or [ ])) app.allow
  ) (permissions.apps or { }));
  allowFile = pkgs.writeText "privacy-allow" (lib.concatLines grants);
  enforced = lib.concatStringsSep " " (permissions.enforceServices or [ ]);
  prune = pkgs.writeShellScript "prune-privacy" ''
    db="/Library/Application Support/com.apple.TCC/TCC.db"
    /usr/bin/sqlite3 -readonly -separator '|' "$db" "select service, client, client_type from access" | while IFS='|' read -r service client kind; do
      service=''${service#kTCCService}
      case " ${enforced} " in *" $service "*) ;; *) continue ;; esac
      case "$client" in com.apple.*|/System/*|/usr/libexec/*|/usr/sbin/*) continue ;; esac
      /usr/bin/grep -qxF "$service $client" ${allowFile} && continue
      if [ "$kind" = 0 ] && /usr/bin/tccutil reset "$service" "$client" >/dev/null 2>&1; then
        echo "privacy: reset $service for $client"
      else
        echo "privacy: remove in System Settings: $service for $client"
      fi
    done
  '';
in {
  config = lib.mkIf (permissions.enforcement or "" == "prune") {
    system.activationScripts.postActivation.text = lib.mkAfter "${prune}";
  };
}
