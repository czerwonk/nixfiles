{ pkgs, ... }:

{
  home = {
    packages = with pkgs; [
      ansible
      ansible-lint
      ansible-role
      lxml
      ncclient
    ];
  };
}
