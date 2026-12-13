{ config, pkgs, lib, inputs, ... }:
let
  settings = config.settings.apps.gaming.btremu;
  packages = inputs.btremu.packages.${pkgs.stdenv.hostPlatform.system};
  btremu = packages.btremu;
  # the bundle is BTREMU_ASSET_ROOT, so its bin/ and share/ are every emulator's own
  # binaries and desktop entries; a profile should publish only btremu's own two
  environment = ''
    export BTREMU_TARGET="''${BTREMU_TARGET:-${settings.target}}"
    ${lib.optionalString (settings.root != null) ''export BTREMU_ROOT="''${BTREMU_ROOT:-${settings.root}}"''}
  '';
  launcher = name: pkgs.writeShellScript "btremu-${name}" (environment + ''
    exec ${btremu}/bin/${name} "$@"
  '');
  btremuProfile = pkgs.runCommand "btremu-profile" { meta.mainProgram = "btremu"; } ''
    mkdir -p "$out/bin" "$out/share/applications"
    ln -s ${launcher "btremu"} "$out/bin/btremu"
    ln -s ${launcher "btremu-es-de"} "$out/bin/btremu-es-de"
    ln -s ${btremu}/share/applications/btremu.desktop "$out/share/applications/btremu.desktop"
    install -Dm644 ${packages.es-de}/share/icons/hicolor/scalable/apps/org.es_de.frontend.svg \
      "$out/share/icons/hicolor/scalable/apps/es-de.svg"
  '';
in lib.mkIf settings.enable {
  # BTREmu keeps every asset, saves and settings included, under the library root; what it
  # writes elsewhere is disposable state in ~/.cache/btremu, so nothing of its own persists.
  environment.systemPackages = [ btremuProfile ];
  environment.sessionVariables = { BTREMU_TARGET = settings.target; }
    // lib.optionalAttrs (settings.root != null) { BTREMU_ROOT = settings.root; };
  # Every target's library is its Drive folder, in place under ~/Drive; BTRDrive keeps it downloaded.
  settings.apps.utils.btrdrive = lib.mkIf (settings.drive != null) {
    pinned = [ settings.drive ];
    ignore = [ "*.btremu-partial" "*.btremu-tmp" "*.btremu-link" ];  # unfinished downloads and links that only mean something here
  };
}
