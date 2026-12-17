{ lib, ... }:

{
  programs.gpg = {
    enable = lib.mkDefault true;
    settings = {
      auto-key-retrieve = true;
      no-emit-version = true;
    };
    # Access the YubiKey via pcscd instead of claiming the USB interface, so other pcscd
    # clients (age-plugin-yubikey) get it after scdaemon exits without a re-plug.
    # No pcsc-shared: it re-selects the applet per operation, which drops the verified PIN.
    scdaemonSettings.disable-ccid = true;
  };

  services.gpg-agent = {
    enable = lib.mkDefault false;
    enableScDaemon = true;
    enableSshSupport = true;
    defaultCacheTtl = 7200;
    maxCacheTtl = 86400;
  };
}
