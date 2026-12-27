{ pkgs, inputs, settings ? null }:
(inputs.btrc.lib.buildPackage pkgs) {
  name = "wow-tools";
  src = pkgs.lib.fileset.toSource {
    root = ../../..;
    fileset = pkgs.lib.fileset.unions [
      ./btrc.toml
      ./Lock.btrc
      ./Install.btrc
      ./Settings.btrc
      ./bin
      ../../../lib/support
    ];
  };
  packages = {
    wow-addons-lock = "pkgs/gaming/wow/bin/lock";
    wow-addons-install = "pkgs/gaming/wow/bin/install";
    wow-settings = "pkgs/gaming/wow/bin/settings";
  };
  postInstall = ''
    wrapProgram "$out/bin/wow-addons-lock" --prefix PATH : ${pkgs.lib.makeBinPath [ pkgs.curl pkgs.nix pkgs.git pkgs.coreutils ]}
    wrapProgram "$out/bin/wow-addons-install" --prefix PATH : ${pkgs.lib.makeBinPath [ pkgs.libarchive ]} \
      ${pkgs.lib.optionalString (settings != null) "--add-flags ${pkgs.lib.escapeShellArg (toString settings)}"}
    ${pkgs.lib.optionalString (settings != null) ''
      wrapProgram "$out/bin/wow-settings" --append-flags ${pkgs.lib.escapeShellArg (toString settings)}
    ''}
  '';
}
