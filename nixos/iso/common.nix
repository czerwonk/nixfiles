{
  imports = [
    ../common.nix
    ../zfs
  ];

  boot.zfs.forceImportRoot = false;
  services.sanoid.enable = false;

  networking.firewall.enable = true;
  networking.nftables.enable = true;

  security.audit.enable = false;
  security.auditd.enable = false;
  security.allowUserNamespaces = true;

  # YubiKey smartcard access (PIV, OATH, OpenPGP), e.g. for age-plugin-yubikey
  services.pcscd.enable = true;

  my.services.openssh-server = {
    enable = true;
    openFirewall = true;
  };
}
