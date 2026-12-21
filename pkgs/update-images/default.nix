{ pkgs, ... }:

pkgs.writeShellApplication {
  name = "update-images";
  runtimeInputs = with pkgs; [
    crane
    coreutils
    findutils
  ];
  text = builtins.readFile ./update-images.sh;
}
