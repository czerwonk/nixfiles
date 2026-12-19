{ lib, config, ... }:

with lib;

let
  cfg = config.my.services.monitoring;

in
{
  config = mkIf cfg.enable {
    services.prometheus.alertmanager = {
      enable = true;
      listenAddress = "127.0.0.1";
      webExternalUrl = "https://alertmanager.routing.rocks";
      environmentFile = cfg.alertmanagerEnvironmentFile;
      configuration = {
        route = {
          group_by = [ "..." ];
          group_wait = "30s";
          receiver = "pagerduty";
        };
        receivers = [
          {
            name = "pagerduty";
            pagerduty_configs = [
              {
                routing_key = "$PAGERDUTY_TOKEN";
                send_resolved = true;
                severity = "{{ .GroupLabels.severity }}";
              }
            ];
          }
        ];
      };
    };
  };
}
