# The development shell: the pinned build tool, compiler, formatter, LSP, nixd, and the native libraries the tools bind.
{ pkgs, btrc }:
let
  inherit (btrc.packages.${pkgs.stdenv.hostPlatform.system}) btrc-build btrc-format btrcpy btrc-lsp btrc-test btrcdoc btrc-editor;
  nativeLibraries = [ pkgs.curl pkgs.openssl pkgs.libsodium ]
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
    btrc-test
    btrcdoc
    btrc-editor
    (import ../pkgs/dev/nixd/package.nix { inherit pkgs; })
    pkgs.git
    pkgs.ripgrep
    pkgs.coreutils
    pkgs.stdenv.cc
    pkgs.pkg-config
  ];
  shellHook = ''
    export CC="${pkgs.stdenv.cc}/bin/cc"
    export CXX="${pkgs.stdenv.cc}/bin/c++"
    export PKG_CONFIG="${pkgs.pkg-config}/bin/pkg-config"
  '';
}
