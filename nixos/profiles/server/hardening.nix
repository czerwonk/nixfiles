{ config, lib, ... }:

{
  options.my.hardening.allowUsbStorage = lib.mkEnableOption "the usb-storage kernel module";

  config = {
    boot.blacklistedKernelModules = [
      "firewire-core"
    ]
    ++ lib.optional (!config.my.hardening.allowUsbStorage) "usb-storage";

    my.services.crowdsec.enable = true;
  };
}
