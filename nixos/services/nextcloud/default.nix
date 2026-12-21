{
  pkgs,
  lib,
  config,
  ...
}:

with lib;

let
  nextcloudDomain = "nextcloud.routing.rocks";
  timezone = "Europe/Berlin";
  cfg = config.my.services.nextcloud;
  apacheImage = "docker.io/nextcloud/aio-apache@sha256:fc92390022a0dab1d7dfdc1082847d4d40d24549b9c367c2981aa20b2037f53c";
  databaseImage = "docker.io/nextcloud/aio-postgresql@sha256:d11db373e0e5113a8fd5ebbb8d3e763fe37d76de4acd0858af42802b8cfdc456";
  nextcloudImage = "docker.io/nextcloud/aio-nextcloud@sha256:45dbe206e1cbf3ca580ba5e0f86da23b64cfe677561b3c3ed4233443f764ec62";
  redisImage = "docker.io/nextcloud/aio-redis@sha256:3d39c281c376487b3a7367ba8aa5e6b58a4084d9449d5f779e0bde8419654db5";
  notifyPushImage = "docker.io/nextcloud/aio-notify-push@sha256:915a8287085332a22ef3066705dfe98f842bd410fcac3d6dd368b6d57c81742a";

in
{
  options = {
    my.services.nextcloud = {
      enable = mkEnableOption "Nextcloud (All In One)";

      databaseEnvironmentFile = mkOption {
        type = types.path;
        description = "Environment file for the PostgreSQL container with POSTGRES_PASSWORD, read at container start";
      };

      nextcloudEnvironmentFile = mkOption {
        type = types.path;
        description = "Environment file for the Nextcloud container with POSTGRES_PASSWORD, REDIS_HOST_PASSWORD and ADMIN_PASSWORD, read at container start";
      };

      redisEnvironmentFile = mkOption {
        type = types.path;
        description = "Environment file for the Redis container with REDIS_HOST_PASSWORD, read at container start";
      };

      notifyPushEnvironmentFile = mkOption {
        type = types.path;
        description = "Environment file for the notify_push container with REDIS_HOST_PASSWORD and POSTGRES_PASSWORD, read at container start";
      };
    };
  };

  config = mkIf cfg.enable {
    systemd.services.podman-create-nextcloud-net = {
      serviceConfig = {
        Type = "oneshot";

        ProtectSystem = "strict";
        ProtectHostname = true;
        ProtectClock = true;
        ProtectControlGroups = true;
        ProtectKernelTunables = true;
        ProtectKernelModules = true;

        ReadWritePaths = [
          "/etc/containers"
          "/var/lib/containers"
        ];

        ExecPaths = [ "/nix/store" ];
        NoExecPaths = [ "/" ];
      };
      wantedBy = [
        "podman-nextcloud-aio-apache.service"
        "podman-nextcloud-aio-database.service"
        "podman-nextcloud-aio-nextcloud.service"
        "podman-nextcloud-aio-notify-push.service"
        "podman-nextcloud-aio-redis.service"
      ];
      path = [ pkgs.podman ];
      script = ''
        podman network exists nextcloud || podman network create nextcloud
      '';
    };

    virtualisation.oci-containers.containers = {
      nextcloud-aio-apache = {
        image = apacheImage;

        autoStart = true;
        extraOptions = [
          "--network=nextcloud"
          "--read-only"
          "--read-only-tmpfs"
          "--mount=type=tmpfs,destination=/var/log/supervisord,rw=true"
          "--mount=type=tmpfs,destination=/var/run/supervisord,rw=true"
          "--mount=type=tmpfs,destination=/usr/local/apache2/logs,rw=true"
          "--mount=type=tmpfs,destination=/home/www-data,rw=true"
          "--no-healthcheck"
          "--user=33"
        ];

        environment = {
          NC_DOMAIN = "${nextcloudDomain}";
          NEXTCLOUD_HOST = "nextcloud-aio-nextcloud";
          NOTIFY_PUSH_HOST = "nextcloud-aio-notify-push";
          TZ = "${timezone}";
          APACHE_PORT = "11000";
          APACHE_MAX_SIZE = "10737418240";
          APACHE_MAX_TIME = "3600";
        };

        volumes = [
          "nextcloud_aio_nextcloud:/var/www/html:ro"
          "nextcloud_aio_apache:/mnt/data:rw"
        ];

        ports = [
          "127.0.0.1:11000:11000"
        ];
      };

      nextcloud-aio-database = {
        image = databaseImage;

        autoStart = true;
        extraOptions = [
          "--network=nextcloud"
          "--read-only"
          "--shm-size=268435456"
          "--mount=type=tmpfs,destination=/var/run/postgresql,rw=true"
          "--user=999"
        ];

        environment = {
          POSTGRES_USER = "nextcloud";
          POSTGRES_DB = "nextcloud_database";
          TZ = "${timezone}";
          PGTZ = "${timezone}";
        };
        environmentFiles = [ cfg.databaseEnvironmentFile ];

        volumes = [
          "nextcloud_aio_database:/var/lib/postgresql/data:rw"
          "nextcloud_aio_database_dump:/mnt/data:rw"
        ];
      };

      nextcloud-aio-nextcloud = {
        image = nextcloudImage;

        autoStart = true;
        extraOptions = [
          "--network=nextcloud"
        ];

        environment = {
          TZ = "${timezone}";
          NEXTCLOUD_HOST = "nextcloud-aio-nextcloud";
          NEXTCLOUD_DATA_DIR = "/mnt/ncdata";
          POSTGRES_HOST = "nextcloud-aio-database";
          POSTGRES_DB = "nextcloud_database";
          POSTGRES_USER = "nextcloud";
          REDIS_HOST = "nextcloud-aio-redis";
          NC_DOMAIN = "${nextcloudDomain}";
          ADMIN_USER = "admin";
          OVERWRITEHOST = "${nextcloudDomain}";
          OVERWRITEPROTOCOL = "https";
          COLLABORA_ENABLED = "no";
          UPDATE_NEXTCLOUD_APPS = "yes";
          REMOVE_DISABLED_APPS = "yes";
          IMAGINARY_ENABLED = "no";
          TALK_ENABLED = "no";
          FULLTEXTSEARCH_ENABLED = "no";
          ONLYOFFICE_ENABLED = "no";
          WHITEBOARD_ENABLED = "no";
          CLAMAV_ENABLED = "no";
          PHP_UPLOAD_LIMIT = "10G";
          PHP_MEMORY_LIMIT = "512M";
          PHP_MAX_TIME = "3600";
          ADDITIONAL_APKS = "imagemagick";
          ADDITIONAL_PHP_EXTENSIONS = "imagick";
          APACHE_HOST = "nextcloud-aio-apache";
          APACHE_PORT = "11000";
        };
        environmentFiles = [ cfg.nextcloudEnvironmentFile ];

        volumes = [
          "nextcloud_aio_nextcloud:/var/www/html:rw"
          "nextcloud_aio_nextcloud_data:/mnt/ncdata:rw"
        ];

        dependsOn = [
          "nextcloud-aio-database"
          "nextcloud-aio-redis"
        ];
      };

      nextcloud-aio-redis = {
        image = redisImage;

        autoStart = true;
        extraOptions = [
          "--network=nextcloud"
          "--read-only"
          "--user=999"
        ];

        environment = {
          TZ = "${timezone}";
        };
        environmentFiles = [ cfg.redisEnvironmentFile ];

        volumes = [
          "nextcloud_aio_redis:/data:rw"
        ];
      };

      nextcloud-aio-notify-push = {
        image = notifyPushImage;

        autoStart = true;
        extraOptions = [
          "--network=nextcloud"
          "--read-only"
          "--user=33"
        ];

        environment = {
          NC_DOMAIN = "${nextcloudDomain}";
          NEXTCLOUD_HOST = "nextcloud-aio-nextcloud";
          REDIS_HOST = "nextcloud-aio-redis";
          POSTGRES_HOST = "nextcloud-aio-database";
          POSTGRES_DB = "nextcloud_database";
          POSTGRES_USER = "nextcloud";
        };
        environmentFiles = [ cfg.notifyPushEnvironmentFile ];

        volumes = [
          "nextcloud_aio_nextcloud:/nextcloud:ro"
        ];
      };
    };

    services.caddy.virtualHosts."nextcloud.routing.rocks".extraConfig = ''
      import private

      reverse_proxy * 127.0.0.1:11000

      encode gzip
    '';

    services.restic.backups.nextcloud = {
      initialize = true;
      paths = [
        "/var/lib/containers/storage/volumes/nextcloud_aio_nextcloud_data/_data"
      ];
      pruneOpts = [
        "--keep-daily 7"
      ];
    };
  };
}
