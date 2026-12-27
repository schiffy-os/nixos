{ pkgs, inputs }:
(import ../lib/build-tools.nix { inherit pkgs inputs; }) {
  name = "steam-tools";
  sources = [
    ./lib
    ./shortcuts
    ./bin
    ../lib
    ../../../lib/support
  ];
  # shortcuts/btrc.toml names the Steam package of schiffy-gaming/steam-cli beside shortcuts.
  preBuild = "ln -s ${inputs.steam-cli} pkgs/gaming/steam/steam-cli";
  packages = {
    configure-steam-apps = "steam/bin/configure";
    install-steam-shortcuts = "steam/bin/install-shortcuts";
  };
}
