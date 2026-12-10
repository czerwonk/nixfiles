{ pkgs, lib, ... }:

pkgs.writeShellScriptBin "load-env-sops" ''
  identity="''${1:-$HOME/.config/sops/age/yubikey-identity.txt}"
  wrapped="''${2:-$HOME/.config/sops/age/pq-key.age}"

  key="$(PATH="${lib.makeBinPath [ pkgs.age-plugin-yubikey ]}:$PATH" \
    ${pkgs.age}/bin/age -d -i "$identity" "$wrapped" \
    | ${lib.getExe pkgs.gnugrep} -E '^AGE-(SECRET-KEY|PLUGIN)-')" || exit 1

  printf 'export SOPS_AGE_KEY=%q\n' "$key"
''
