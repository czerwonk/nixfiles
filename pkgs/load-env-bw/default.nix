{ pkgs, lib, ... }:

import ../load-env { inherit pkgs lib; } {
  name = "load-env-bw";
  script = ./load-env-bw.sh;
  runtimeInputs = with pkgs; [
    bitwarden-cli
    jq
  ];
}
