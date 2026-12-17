{ pkgs, ... }:

{
  hardware.flipperzero.enable = true;
  environment.systemPackages = [ pkgs.qFlipper ];
}
