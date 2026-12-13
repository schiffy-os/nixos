{ config, pkgs, lib, inputs, ... }:
let
  user = config.settings.users.admin.username;
  group = config.users.users.${user}.group;
  home = "/home/${user}";
  protonDir = "${home}/Games/proton";
  compatDir = "${home}/.local/share/Steam/compatibilitytools.d";
  enabled = config.settings.apps.gaming.steam.proton.enable;
  proton = inputs.proton.packages.${pkgs.stdenv.hostPlatform.system}.proton.override {  # schiffy-gaming/proton
    inherit (config.settings.apps.gaming.steam.proton) extraFiles;
  };
  path = "${protonDir}/${proton.pname}";  # canonical, persisted with ~/Games
  steamPath = "${compatDir}/${proton.pname}";
in lib.mkMerge [
  {
    # Export both locations so anything in the OS can launch this build.
    _module.args.proton = {
      name = proton.pname;
      package = proton;
      inherit path steamPath;
    };
  }
  (lib.mkIf enabled {
    # Steam still needs it discoverable under its own tools directory.
    programs.steam.extraCompatPackages = [ proton ];

    system.activationScripts.protonCompatTool = lib.stringAfter [ "userFolder" ] ''
      export PATH="${pkgs.coreutils}/bin:$PATH"
      link_tool() {  # replace our symlink, preserve anything installed by hand
        target="$1"
        if [ -L "$target" ] || [ ! -e "$target" ]; then
          ln -sfn "${proton}" "$target"
        else
          backup="$target.manual-backup"
          [ -e "$backup" ] && backup="$backup.$(date +%s)"
          mv "$target" "$backup"
          ln -s "${proton}" "$target"
        fi
        chown -h ${user}:${group} "$target"
      }

      user_folder "${protonDir}"
      user_folder "${compatDir}"
      link_tool "${path}"
      link_tool "${steamPath}"
      ${import ./dead-links.nix { inherit pkgs; }} "${protonDir}" "${compatDir}"
    '';
  })
]
