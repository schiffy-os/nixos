{ config, lib, pkgs, ... }:
# Launch agents and daemons are declared: anything in the three launchd folders whose label is not in
# settings.macos.background.allow (or managed by nix-darwin or Determinate) is booted out and moved to a
# quarantine folder. A daemon re-runs this whenever one of those folders changes, so installers that put
# their agents back (Adobe, Google) lose them again within seconds.
let
  cfg = config.settings.macos.background;
  admin = config.settings.users.admin;
  quarantine = "/Library/Application Support/nix-darwin/quarantine";
  allowFile = pkgs.writeText "launch-items-allow" (lib.concatLines cfg.allow);
  prune = pkgs.writeShellScript "prune-launch-items" ''
    uid=$(/usr/bin/id -u ${admin.username})
    for dir in /Library/LaunchDaemons /Library/LaunchAgents "${admin.homeDirectory}/Library/LaunchAgents"; do
      [ -d "$dir" ] || continue
      for item in "$dir"/*; do
        [ -e "$item" ] || continue
        case "$item" in
          *.plist) label=$(/usr/bin/plutil -extract Label raw -o - "$item" 2>/dev/null || /usr/bin/basename "$item" .plist) ;;
          *) label="" ;;
        esac
        case "$label" in org.nixos.*|systems.determinate.*) continue ;; esac
        if [ -n "$label" ] && /usr/bin/grep -qxF "$label" ${allowFile}; then continue; fi
        if [ -n "$label" ]; then
          case "$dir" in
            /Library/LaunchDaemons) /bin/launchctl bootout system "$item" 2>/dev/null ;;
            *) /bin/launchctl bootout "gui/$uid" "$item" 2>/dev/null ;;
          esac
        fi
        /bin/mkdir -p "${quarantine}$dir"
        /bin/mv -f "$item" "${quarantine}$dir/"
        if [ -n "$label" ] && [ -e "/Library/PrivilegedHelperTools/$label" ]; then
          /bin/mkdir -p "${quarantine}/Library/PrivilegedHelperTools"
          /bin/mv -f "/Library/PrivilegedHelperTools/$label" "${quarantine}/Library/PrivilegedHelperTools/"
        fi
        echo "launch items: disabled ''${label:-$item}"
      done
    done
  '';
in {
  config = lib.mkIf cfg.enforce {
    system.activationScripts.postActivation.text = lib.mkAfter "${prune}";
    launchd.daemons.prune-launch-items.serviceConfig = {
      ProgramArguments = [ "${prune}" ];
      WatchPaths = [ "/Library/LaunchDaemons" "/Library/LaunchAgents" "${admin.homeDirectory}/Library/LaunchAgents" ];
      RunAtLoad = true;
      StandardOutPath = "/var/log/prune-launch-items.log";
      StandardErrorPath = "/var/log/prune-launch-items.log";
    };
  };
}
