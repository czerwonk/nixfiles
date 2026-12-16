{ pkgs, ... }:

pkgs.mkShell {
  packages = import ./packages.nix { inherit pkgs; };
}
