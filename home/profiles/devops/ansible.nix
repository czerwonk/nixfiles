{ pkgs, ... }:

{
  home = {
    packages = with pkgs; [
      (python3.withPackages (
        ps: with ps; [
          ansible
          ansible-core
          lxml
          ncclient
          pywinrm
        ]
      ))
      ansible-lint
      ansible-role
    ];
  };
}
