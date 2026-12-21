{
  pkgs,
  lib,
  config,
  ...
}:

with lib;

let
  cfg = config.my.services.freshrss;
  image = "lscr.io/linuxserver/freshrss:1.31.0@sha256:d087cc5d1742572c17fefd144da10d95319b66474f546ceb819bd642c5ec7b75";

in
{
  options = {
    my.services.freshrss = {
      enable = mkEnableOption "FreshRSS";
    };
  };

  config = mkIf cfg.enable {
    virtualisation.oci-containers.containers = {
      freshrss = {
        inherit image;

        autoStart = true;

        environment = {
          PUID = "1000";
          PGID = "1000";
          TZ = "Europe/Berlin";
        };

        ports = [ "127.0.0.1:1080:80" ];

        volumes = [
          "freshrss_data:/config"
        ];
      };
    };

    services.caddy.virtualHosts."rss.routing.rocks".extraConfig = ''
      import private

      reverse_proxy * 127.0.0.1:1080
    '';

    services.restic.backups.freshrss = {
      initialize = true;
      paths = [
        "/var/lib/containers/storage/volumes/freshrss_data/_data/"
      ];
      pruneOpts = [
        "--keep-daily 7"
      ];
    };
  };
}
