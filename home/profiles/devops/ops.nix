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
      kubescape
      mysql-shell
      net-reduce
      opentofu
      semgrep
      sops
      syft
      termshark
      terrascan
      testssl
      vault
      vegeta
    ];
  };

  programs.zsh.shellAliases = {
    # scdaemon holds the YubiKey exclusively; stop it so age-plugin-yubikey can reach the card
    sops-unlock = ''gpgconf --kill scdaemon; eval "$(${lib.getExe pkgs.load-env-age})"'';
  };

  programs.secretspec.enable = true;
}
