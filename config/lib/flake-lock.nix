# Reads a root input from flake.lock by following nodes.root.inputs.<name>, because Nix renumbers
# duplicate input names (nixpkgs, nixpkgs_2, nixpkgs_3) whenever another flake pins its own copy.
let
  lock = builtins.fromJSON (builtins.readFile ../../flake.lock);
  node = name: lock.nodes.${lock.nodes.root.inputs.${name}}.locked;
  stripFlakeMeta = attrs: builtins.removeAttrs attrs [
    "narHash" "lastModified" "lastModifiedDate" "revCount" "dirtyRev" "dirtyShortRev"
  ];
in {
  inherit node;
  fetch = name: let locked = node name; in builtins.fetchTree { inherit (locked) type owner repo rev narHash; };
  flake = name: builtins.getFlake (builtins.flakeRefToString (stripFlakeMeta (node name)));
}
