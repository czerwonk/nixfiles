{ pkgs }:

let
  jdk = pkgs.openjdk21.override (
    pkgs.lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
      enableJavaFX = true;
    }
  );
in
[
  jdk
  pkgs.jdt-language-server
]
