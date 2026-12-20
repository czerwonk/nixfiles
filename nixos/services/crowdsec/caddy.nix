{ lib, config, ... }:

with lib;

let
  cfg = config.my.services.crowdsec;

in
{
  config = mkIf (cfg.enable && config.services.caddy.enable) {
    services.crowdsec.hub.collections = [ "crowdsecurity/caddy" ];

    services.crowdsec.extraGroups = [ config.services.caddy.group ];

    services.crowdsec.settings.acquisitions = [
      {
        filenames = [ "${config.services.caddy.logDir}/access-*.log" ];
        labels.type = "caddy";
      }
    ];
  };
}
