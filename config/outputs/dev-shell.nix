# The development shell: the pinned build tool, compiler and LSP, nixd, and the native libraries the tools bind.
{ pkgs, btrc }:
let
  inherit (btrc.packages.${pkgs.stdenv.hostPlatform.system}) btrc-build btrc-format btrcpy btrc-lsp;
  nativeLibraries = [ pkgs.liblzf pkgs.zlib pkgs.curl pkgs.openssl pkgs.glib pkgs.libsodium ]
    ++ pkgs.lib.optionals pkgs.stdenv.hostPlatform.isLinux [ pkgs.cryptsetup pkgs.libxcrypt pkgs.pam pkgs.libdrm pkgs.libvncserver pkgs.libpng pkgs.libjpeg_turbo ];
in
pkgs.mkShell {
  buildInputs = nativeLibraries;
  CPATH = pkgs.lib.makeSearchPath "include" (map pkgs.lib.getDev nativeLibraries);
  packages = [
    btrc-build
    btrc-format
    btrcpy
    btrc-lsp
    (import ../pkgs/dev/nixd/package.nix { inherit pkgs; })
    pkgs.git
    pkgs.ripgrep
    pkgs.coreutils
    pkgs.stdenv.cc
    pkgs.pkg-config
  ];
  # By path: btrc-native-plan's wrapper prepends btrc's own stdenv.cc on PATH, whose glibc can differ from this shell's libraries.
  shellHook = ''
    export CC="${pkgs.stdenv.cc}/bin/cc"
    export CXX="${pkgs.stdenv.cc}/bin/c++"
    export PKG_CONFIG="${pkgs.pkg-config}/bin/pkg-config"
  '';
}
