{ pkgs, lib, ... }:

import ../load-env { inherit pkgs lib; } {
  name = "load-env-age";
  script = ./load-env-age.sh;
  runtimeInputs = with pkgs; [
    age
    age-plugin-yubikey
    gnugrep
  ];
}
