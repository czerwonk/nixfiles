{ pkgs, ... }:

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
      inspec
      lynis
      load-env-sops
      mysql-shell
      net-reduce
      opentofu
      sops
      syft
      termshark
      terrascan
      vegeta
    ];
  };

  programs.secretspec.enable = true;
}
