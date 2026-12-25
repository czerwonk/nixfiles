{
  lib,
  config,
  ...
}:

with lib;

let
  cfg = config.my.services.freshrss;
  image = "lscr.io/linuxserver/freshrss:1.31.1@sha256:1ee400f50744decc9db26baabd3e0be73a4679516cd531afc14396583402408c";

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
