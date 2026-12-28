{ config, inputs, lib, pkgs, ... }:
let
  system = pkgs.stdenv.hostPlatform.system;
  user = config.settings.users.admin.username;
  btrc = inputs.btrc.packages.${system};
  inherit (btrc) btrc-build btrc-editor btrc-lsp;
  btrcExtension = pkgs.stdenvNoCC.mkDerivation {
    pname = "vscode-extension-btrc-dev-btrc";
    version = "0.2.0";
    dontUnpack = true;
    dontConfigure = true;
    nativeBuildInputs = [ btrc-editor btrc-build ];
    buildPhase = ''
      export HOME="$TMPDIR"
      mkdir -p stage
      cp ${inputs.btrc-vscode}/extension.js stage/extension.js
      cp ${inputs.btrc-vscode}/icon.png stage/icon.png
      cp ${inputs.btrc-vscode}/README.md stage/README.md
      cp ${inputs.btrc-vscode}/LICENSE.txt stage/LICENSE.txt
      btrc-editor extension stage > /dev/null
    '';
    installPhase = ''
      extDir="$out/share/vscode/extensions/btrc-dev.btrc"
      mkdir -p "$extDir"
      cp stage/package.json stage/grammar.json stage/language.json stage/extension.js stage/icon.png stage/README.md stage/LICENSE.txt "$extDir/"
    '';
    passthru = {
      vscodeExtPublisher = "btrc-dev";
      vscodeExtName = "btrc";
      vscodeExtUniqueId = "btrc-dev.btrc";
    };
  };
in lib.mkIf config.settings.apps.dev.vscode.enable {
  settings.disk.immutability.persist.paths = [
    "${config.settings.users.admin.homeDirectory}/.config/Code"
    "${config.settings.users.admin.homeDirectory}/.vscode"
  ];
  home-manager.users.${user} = {
    home.packages = [ btrc-lsp btrc-editor ];
    programs.vscode = {
      enable = true;
      package = pkgs.vscode;
      mutableExtensionsDir = true;
      profiles.default.extensions = [ btrcExtension ];
    };
  };
}
