{
  pkgs,
  lib,
  config,
  ...
}:

with lib;

let
  cfg = config.my.services.matrix;
  synapseImage = "docker.io/matrixdotorg/synapse:v1.167.1@sha256:7349ce7195d8154b9aa1ba683cbae695d94b8eae172819bd3b372b94f2eb0550";
  postgresImage = "docker.io/postgres:16-alpine@sha256:e7642ac3e515e24afb33f63eb6a21f3326e4c0ae6110129f5ef206ee48502c93";
  backup = pkgs.writeShellScriptBin "matrix-db-backup" (builtins.readFile ./db-backup.sh);

in
{
  options = {
    my.services.matrix = {
      enable = mkEnableOption "Matrix";

      databaseEnvironmentFile = mkOption {
        type = types.path;
        description = "Environment file for the PostgreSQL container with POSTGRES_PASSWORD, read at container start";
      };
    };
  };

  config = mkIf cfg.enable {
    systemd.services.podman-create-matrix-net = {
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
      wantedBy = [ "podman-matrix-synapse.service" ];
      path = [ pkgs.podman ];
      script = ''
        podman network exists matrix || podman network create matrix
      '';
    };

    virtualisation.oci-containers.containers = {
      matrix-synapse = {
        image = synapseImage;

        autoStart = true;
        extraOptions = [
          "--network=matrix"
        ];
        user = "991:991";

        environment = {
          SYNAPSE_SERVER_NAME = "matrix.routing.rocks";
          SYNAPSE_REPORT_STATS = "no";
        };

        volumes = [
          "matrix_homeserver_data:/data"
        ];

        dependsOn = [
          "matrix-db"
        ];

        ports = [
          "127.0.0.1:8008:8008"
        ];
      };

      matrix-db = {
        image = postgresImage;

        autoStart = true;
        extraOptions = [
          "--network=matrix"
        ];

        environment = {
          POSTGRES_USER = "synapse";
          POSTGRES_DB = "synapse";
          POSTGRES_INITDB_ARGS = "--encoding='UTF8' --lc-collate='C' --lc-ctype='C'";
        };
        environmentFiles = [ cfg.databaseEnvironmentFile ];

        volumes = [
          "matrix_db_data:/var/lib/postgresql/data"
        ];
      };
    };

    systemd.timers = {
      matrix-db-backup = {
        timerConfig = {
          Unit = "matrix-db-backup.service";
          OnCalendar = "*-*-* 00:00:00";
        };
        wantedBy = [ "timers.target" ];
        partOf = [ "matrix-db-backup.service" ];
      };
    };

    systemd.services = {
      matrix-db-backup = {
        description = "Matrix Database Backup";
        path = with pkgs; [
          podman
          podman-compose
          gzip
        ];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = "${backup}/bin/matrix-db-backup";

          ProtectSystem = "strict";
          ProtectHostname = true;
          ProtectClock = true;
          ProtectControlGroups = true;
          ProtectKernelTunables = true;
          ProtectKernelModules = true;
          PrivateDevices = true;

          ReadWritePaths = [
            "/data/backup"
            "/var/lib/containers/storage"
          ];

          ExecPaths = [ "/nix/store" ];
          NoExecPaths = [ "/" ];
        };
      };
    };

    services.caddy.extraConfig = lib.mkAfter ''
      (matrix-well-known-header) {
        header Access-Control-Allow-Origin "*"
        header Access-Control-Allow-Methods "GET, POST, PUT, DELETE, OPTIONS"
        header Access-Control-Allow-Headers "Origin, X-Requested-With, Content-Type, Accept, Authorization"
        header Content-Type "application/json"
      }
    '';

    services.caddy.virtualHosts."routing.rocks".extraConfig = lib.mkAfter ''
      import common

      handle /.well-known/matrix/server {
        import matrix-well-known-header
        respond `{"m.server":"matrix.routing.rocks:443"}`
      }

      handle /.well-known/matrix/client {
        import matrix-well-known-header
        respond `{
          "m.homeserver": {"base_url": "https://matrix.routing.rocks"},
          "m.identity_server": {"base_url": "https://vector.im"}
        }`
      }
    '';

    services.caddy.virtualHosts."matrix.routing.rocks".extraConfig = ''
      reverse_proxy /_matrix/* 127.0.0.1:8008
      reverse_proxy /_synapse/client/* 127.0.0.1:8008

      header {
        X-Content-Type-Options nosniff
        Referrer-Policy  strict-origin-when-cross-origin
        Strict-Transport-Security "max-age=63072000; includeSubDomains;"
        Permissions-Policy "accelerometer=(), camera=(), geolocation=(), gyroscope=(), magnetometer=(), microphone=(), payment=(), usb=(), interest-cohort=()"
        X-Frame-Options SAMEORIGIN
        X-XSS-Protection 1
        X-Robots-Tag none
        -server
      }
    '';

    services.restic.backups.matrix = {
      initialize = true;
      paths = [
        "/var/lib/containers/storage/volumes/matrix_homeserver_data/_data"
        "/data/backup/matrix"
      ];
      pruneOpts = [
        "--keep-daily 7"
      ];
    };
  };
}
