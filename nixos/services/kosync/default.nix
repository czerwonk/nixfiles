{
  lib,
  config,
  ...
}:

with lib;

let
  cfg = config.my.services.kosync;
  image = "docker.io/koreader/kosync:latest@sha256:bb3f13615365703315a43b9059f65e71e876440f867e23a42bf27f2fa18264e1";

in
{
  options = {
    my.services.kosync = {
      enable = mkEnableOption "Koreader Sync Server";
    };
  };

  config = mkIf cfg.enable {
    virtualisation.oci-containers.containers = {
      kosync = {
        inherit image;

        autoStart = true;

        environment = {
          TZ = "Europe/Berlin";
        };

        ports = [ "127.0.0.1:7200:7200" ];

        volumes = [
          "kosync-redis-data:/var/lib/redis"
        ];
      };
    };

    services.caddy.virtualHosts."kosync.routing.rocks".extraConfig = ''
      import private

      reverse_proxy * 127.0.0.1:7200 {
        transport http {
          tls_insecure_skip_verify
        }
      }
    '';

    services.restic.backups.kosync = {
      initialize = true;
      paths = [
        "/var/lib/containers/storage/volumes/kosync-redis-data/_data/"
      ];
      pruneOpts = [
        "--keep-daily 7"
      ];
    };
  };
}
