{ pkgs, lib, ... }:

{
  imports = [
    ./common.nix
  ];

  boot.kernelPackages = lib.mkForce pkgs.linuxKernel.packages.linux_7_3;

  environment.systemPackages = with pkgs; [
    linuxKernel.packages.linux_7_3.zfs_2_4
  ];
}
