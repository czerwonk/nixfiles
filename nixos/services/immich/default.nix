{
  pkgs,
  lib,
  config,
  ...
}:

with lib;

let
  cfg = config.my.services.immich;
  serverImage = "ghcr.io/immich-app/immich-server:v3.4.3@sha256:28d427a66d98fd2812211fb596639eab213d3450472b458601cf8de8d2e81440";
  machineLearningImage = "ghcr.io/immich-app/immich-machine-learning:v3.4.3@sha256:a8a8c972335745250e80b45d4bbaa5f011c3d66f17729f4ecb0ce9147d07525d";
  valkeyImage = "docker.io/valkey/valkey:9@sha256:4f4df4329a2987d49cc51196136f523cbba2f8bd331cca23a7d85ca058e2d28d";
  postgresImage = "ghcr.io/immich-app/postgres:14-vectorchord0.4.3-pgvectors0.2.0@sha256:bcf63357191b76a916ae5eb93464d65c07511da41e3bf7a8416db519b40b1c23";
  backup = pkgs.writeShellScriptBin "immich-backup" (builtins.readFile ./backup.sh);
  databaseName = "immich";
  databaseUsername = "postgres";
  environment = {
    IMMICH_VERSION = "v3";
    DB_HOSTNAME = "immich_postgres";
    DB_USERNAME = databaseUsername;
    DB_DATABASE_NAME = databaseName;
    REDIS_HOSTNAME = "immich_redis";
    TZ = "Europe/Berlin";
  };

in
{
  options = {
    my.services.immich = {
      enable = mkEnableOption "Immich - High performance self-hosted photo and video backup solution";

      dataDir = mkOption {
        type = types.str;
        description = "Directory to store the uploaded photos";
        default = "/data/photos";
      };

      serverEnvironmentFile = mkOption {
        type = types.path;
        description = "Environment file for the server container with DB_PASSWORD, read at container start";
      };

      databaseEnvironmentFile = mkOption {
        type = types.path;
        description = "Environment file for the PostgreSQL container with POSTGRES_PASSWORD, read at container start";
      };
    };
  };

  config = mkIf cfg.enable {
    systemd.services.podman-create-immmich-net = {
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
      wantedBy = [ "podman-immich_server.service" ];
      path = [ pkgs.podman ];
      script = ''
        podman network exists immich || podman network create immich
      '';
    };

    virtualisation.oci-containers.containers = {
      immich_server = {
        image = serverImage;

        autoStart = true;
        extraOptions = [
          "--network=immich"
        ];
        user = "1000";

        environment = environment;
        environmentFiles = [ cfg.serverEnvironmentFile ];

        volumes = [
          "${cfg.dataDir}:/usr/src/app/upload"
        ];

        ports = [ "127.0.0.1:3001:2283" ];

        dependsOn = [
          "immich_postgres"
          "immich_redis"
          "immich_machine_learning"
        ];
      };

      immich_machine_learning = {
        image = machineLearningImage;

        autoStart = true;
        extraOptions = [
          "--network=immich"
        ];
        user = "1000";

        environment = environment;

        volumes = [
          "immich_model_cache:/cache"
          "immich_dotcache:/.cache"
          "immich_ml_config:/.config"
        ];
      };

      immich_redis = {
        image = valkeyImage;

        autoStart = true;
        extraOptions = [
          "--network=immich"
        ];

        environment = {
          TZ = "Europe/Berlin";
        };
      };

      immich_postgres = {
        image = postgresImage;

        autoStart = true;
        extraOptions = [
          "--network=immich"
          "--shm-size=128mb"
        ];

        environment = {
          POSTGRES_USER = databaseUsername;
          POSTGRES_DB = databaseName;
        };
        environmentFiles = [ cfg.databaseEnvironmentFile ];

        volumes = [
          "immich_pgdata:/var/lib/postgresql/data"
        ];
      };
    };

    systemd.timers = {
      immich-backup = {
        timerConfig = {
          Unit = "immich-backup.service";
          OnCalendar = "*-*-* 03:00:00";
        };
        wantedBy = [ "timers.target" ];
        partOf = [ "immich-backup.service" ];
      };
    };

    systemd.services = {
      immich-backup = {
        description = "Immich Backup";
        path = with pkgs; [
          podman
          gzip
          gnutar
        ];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = "${backup}/bin/immich-backup";

          ProtectSystem = "strict";
          ProtectHostname = true;
          ProtectClock = true;
          ProtectControlGroups = true;
          ProtectKernelTunables = true;
          ProtectKernelModules = true;
          PrivateDevices = true;

          ReadWritePaths = [
            "/mnt/backup"
            "/var/lib/containers/storage"
          ];

          ExecPaths = [ "/nix/store" ];
          NoExecPaths = [ "/" ];
        };
      };
    };

    services.caddy.virtualHosts."photos.routing.rocks".extraConfig = ''
      import private

      reverse_proxy * 127.0.0.1:3001
    '';
  };
}
