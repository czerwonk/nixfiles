{ pkgs, ... }:

{
  home.packages = import ./packages.nix { inherit pkgs; };
}
