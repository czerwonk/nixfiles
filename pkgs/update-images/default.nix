{ pkgs, ... }:

pkgs.writeShellApplication {
  name = "update-images";
  runtimeInputs = with pkgs; [
    jq
    gawk
    crane
    coreutils
    findutils
  ];
  text = builtins.readFile ./update-images.sh;
}
