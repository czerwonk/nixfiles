{ pkgs, ... }:

{
  home = {
    packages = with pkgs; [
      bottom
      coreutils
      curl
      dejavu_fonts
      dust
      expect
      eza
      fd
      glow
      hexyl
      jq
      openssl_4_1
      p7zip
      perlPackages.JSONPP
      rclone
      ripgrep
      screen
      sd
      sshpass
      watch
      wget
      whois
      wireguard-tools
      yq
    ];
  };
}
