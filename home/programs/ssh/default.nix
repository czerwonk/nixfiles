{ lib, config, ... }:

let
  algorithms = import ../../../lib/ssh-algorithms.nix;
  keyAlgorithms = lib.concatStringsSep "," algorithms.keyAlgorithms;
in
{
  programs.ssh = {
    enable = lib.mkDefault true;
    enableDefaultConfig = false;
    settings = {
      "*" = {
        Compression = false;
        ServerAliveInterval = 10;
        KexAlgorithms = lib.concatStringsSep "," algorithms.kexAlgorithms;
        HostKeyAlgorithms = keyAlgorithms;
        PubkeyAcceptedAlgorithms = keyAlgorithms;
      };
    };
  };

  home.shellAliases = lib.mkIf config.programs.ssh.enable {
    # Legacy devices only: "+" appends to OpenSSH's built-in defaults, which brings back the NIST
    # curves next to SHA-1 ssh-rsa
    ssh-legacy = "ssh -o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa -o KexAlgorithms=+diffie-hellman-group14-sha256";
  };
}
