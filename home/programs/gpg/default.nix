{ lib, ... }:

{
  programs.gpg = {
    enable = lib.mkDefault true;
    settings = {
      auto-key-retrieve = true;
      no-emit-version = true;
    };
    # Access the YubiKey via pcscd and without locking it, so age-plugin-yubikey (PIV)
    # can use it in the same session instead of requiring a re-plug
    scdaemonSettings = {
      disable-ccid = true;
      pcsc-shared = true;
    };
  };

  services.gpg-agent = {
    enable = lib.mkDefault false;
    enableScDaemon = true;
    enableSshSupport = true;
    defaultCacheTtl = 7200;
    maxCacheTtl = 86400;
  };
}
