{ pkgs, ... }:

{
  home = {
    packages = with pkgs; [
      ansible-lint
      ansible-role
    ];
  };

  programs.python.packages =
    ps: with ps; [
      ansible
      ansible-core
      lxml
      ncclient
      pywinrm
    ];
}
