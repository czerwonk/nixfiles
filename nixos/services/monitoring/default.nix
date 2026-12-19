{ lib, config, ... }:

with lib;

let
  cfg = config.my.services.monitoring;

in
{
  imports = [
    ./alertmanager.nix
    ./alloy.nix
    ./caddy.nix
    ./grafana.nix
    ./loki.nix
    ./prometheus.nix
    ./tempo.nix
  ];

  options = {
    my.services.monitoring = {
      enable = mkEnableOption "Prometheus Monitoring Stack";

      alertmanagerEnvironmentFile = mkOption {
        type = types.path;
        description = "Environment file for Alertmanager with PAGERDUTY_TOKEN (Events API token), read at service start";
      };
    };
  };

  config = mkIf cfg.enable {
    security.allowUserNamespaces = true;

    services.prometheus.exporters.blackbox = {
      enable = true;
      configFile = ./blackbox.config.yml;
    };
  };
}
