{ pkgs, lib, ... }:

{
  imports = [
    ./ansible.nix
    ./kubernetes.nix
  ];

  home = {
    packages = with pkgs; [
      age
      crane
      gitleaks
      google-cloud-sdk
      grype
      hyperfine
      mysql-shell
      net-reduce
      opentofu
      sops
      syft
      termshark
      terrascan
      testssl
      vegeta
    ];
  };

  programs.zsh.shellAliases = {
    sops-unlock = ''eval "$(${lib.getExe pkgs.load-env-age})"'';
  };

  programs.secretspec.enable = true;
}
