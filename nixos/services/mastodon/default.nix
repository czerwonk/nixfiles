{
  pkgs,
  lib,
  config,
  ...
}:

with lib;

let
  cfg = config.my.services.mastodon;
  postgresImage = "docker.io/postgres:14-alpine@sha256:e7d9e6aac7fe3232f7661da103aebc0ce38b04105b46af5e9edd5ef6bc343f20";
  redisImage = "docker.io/redis:8-alpine@sha256:7c001f908c1ff6b7cb87fabf75dce17abea4de0f4a4a1e26d94a43a7c2a4ddb2";
  mastodonImage = "ghcr.io/mastodon/mastodon:v5.0.4@sha256:43636fa58e4a441c44ad99aa2366de73f970b01517c69f1a32f8664d9067b526";
  streamingImage = "ghcr.io/mastodon/mastodon-streaming:v5.0.4@sha256:575efd94b36bfd615a3542ee2b61bb3b1355b8e5ed65224410027a1fb4763d52";
  elasticsearchImage = "docker.elastic.co/elasticsearch/elasticsearch:8.16.1@sha256:500b04e9282aeffd083fb8f917ee2c309c99f76c095c79681bd77ab37d6886e6";
  backup = pkgs.writeShellScriptBin "mastodon-db-backup" (builtins.readFile ./db-backup.sh);
  cleanup = pkgs.writeShellScriptBin "mastodon-cleanup" (builtins.readFile ./cleanup.sh);
  env = {
    RAILS_ENV = "production";
    LOCAL_DOMAIN = "routing.rocks";
    WEB_DOMAIN = "social.routing.rocks";
    SINGLE_USER_MODE = "true";

    DB_HOST = "mastodon-db";
    DB_PORT = "5432";
    DB_NAME = "postgres";
    DB_USER = "postgres";
    DB_PASS = "";

    REDIS_HOST = "mastodon-redis";
    REDIS_PORT = "6379";
    REDIS_PASSWORD = "";

    ES_ENABLED = "true";
    ES_HOST = "mastodon-es";
    ES_PORT = "9200";

    VAPID_PUBLIC_KEY = "BDSxNZhhbdxNTKBfSdhdHQG9Dh0n0id2447p8h3bN46hLMcFNJCnxdQ0wn5iiOME2b5DReqcT2h8PibOFUmdajg=";
  };

in
{
  options = {
    my.services.mastodon = {
      enable = mkEnableOption "Mastodon";

      environmentFile = mkOption {
        type = types.path;
        description = "Environment file for the web, streaming and sidekiq containers with VAPID_PRIVATE_KEY, SECRET_KEY_BASE, OTP_SECRET and ACTIVE_RECORD_ENCRYPTION_{DETERMINISTIC_KEY,KEY_DERIVATION_SALT,PRIMARY_KEY}, read at container start";
      };
    };
  };

  config = mkIf cfg.enable {
    systemd.services.podman-create-mastodon-net = {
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
        "podman-mastodon-web.service"
        "podman-mastodon-db.service"
        "podman-mastodon-redis.service"
        "podman-mastodon-es.service"
        "podman-mastodon-streaming.service"
        "podman-mastodon-sidekiq.service"
      ];
      path = [ pkgs.podman ];
      script = ''
        podman network exists mastodon || podman network create mastodon
      '';
    };

    virtualisation.oci-containers.containers = {
      mastodon-db = {
        image = postgresImage;

        autoStart = true;
        extraOptions = [
          "--network=mastodon"
          "--shm-size=268435456"
        ];

        environment = {
          POSTGRES_HOST_AUTH_METHOD = "trust";
        };

        volumes = [
          "mastodon_postgresql-data:/var/lib/postgresql/data"
        ];
      };

      mastodon-redis = {
        image = redisImage;

        autoStart = true;
        extraOptions = [
          "--network=mastodon"
        ];

        volumes = [
          "mastodon_redis-data:/data"
        ];
      };

      mastodon-web = {
        image = mastodonImage;
        cmd = [
          "bundle"
          "exec"
          "puma"
          "-C"
          "config/puma.rb"
        ];

        autoStart = true;
        extraOptions = [
          "--network=mastodon"
        ];

        environment = env;
        environmentFiles = [ cfg.environmentFile ];

        volumes = [
          "mastodon_system-data:/opt/mastodon/public/system"
        ];

        dependsOn = [
          "mastodon-db"
          "mastodon-redis"
          "mastodon-es"
        ];

        ports = [
          "127.0.0.1:3000:3000"
        ];
      };

      mastodon-streaming = {
        image = streamingImage;
        cmd = [
          "node"
          "./streaming/index.js"
        ];

        autoStart = true;
        extraOptions = [
          "--network=mastodon"
        ];

        environment = env;
        environmentFiles = [ cfg.environmentFile ];

        dependsOn = [
          "mastodon-db"
          "mastodon-redis"
        ];
      };

      mastodon-sidekiq = {
        image = mastodonImage;
        cmd = [
          "bundle"
          "exec"
          "sidekiq"
        ];

        autoStart = true;
        extraOptions = [
          "--network=mastodon"
          "--cap-add=NET_BIND_SERVICE"
        ];

        environment = env;
        environmentFiles = [ cfg.environmentFile ];

        volumes = [
          "mastodon_system-data:/opt/mastodon/public/system"
        ];

        dependsOn = [
          "mastodon-db"
          "mastodon-redis"
        ];
      };

      mastodon-es = {
        image = elasticsearchImage;

        autoStart = true;
        extraOptions = [
          "--network=mastodon"
          "--ulimit=memlock=-1:-1"
          "--ulimit=nofile=65536:65536"
        ];

        environment = {
          ES_JAVA_OPTS = "-Xms512m -Xmx512m -Des.enforce.bootstrap.checks=true";
          "xpack.license.self_generated.type" = "basic";
          "xpack.security.enabled" = "false";
          "xpack.watcher.enabled" = "false";
          "xpack.graph.enabled" = "false";
          "xpack.ml.enabled" = "false";
          "bootstrap.memory_lock" = "true";
          "cluster.name" = "es-mastodon";
          "discovery.type" = "single-node";
          "thread_pool.write.queue_size" = "1000";
        };

        volumes = [
          "mastodon_elasticsearch-data:/usr/share/elasticsearch/data"
        ];
      };
    };

    systemd.timers = {
      mastodon-db-backup = {
        timerConfig = {
          Unit = "mastodon-db-backup.service";
          OnCalendar = "*-*-* 00:00:00";
        };
        wantedBy = [ "timers.target" ];
        partOf = [ "mastodon-db-backup.service" ];
      };
      mastodon-cleanup = {
        timerConfig = {
          Unit = "mastodon-cleanup.service";
          OnCalendar = "*-*-* 01:00:00";
        };
        wantedBy = [ "timers.target" ];
        partOf = [ "mastodon-cleanup.service" ];
      };
    };

    systemd.services = {
      mastodon-db-backup = {
        description = "Mastodon Database Backup";
        path = with pkgs; [
          podman
          gzip
        ];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = "${backup}/bin/mastodon-db-backup";
        };
      };
      mastodon-cleanup = {
        description = "Mastodon Clenup Tasks";
        path = with pkgs; [
          podman
        ];
        serviceConfig = {
          Type = "oneshot";
          ExecStart = "${cleanup}/bin/mastodon-cleanup";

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

    services.caddy.virtualHosts."routing.rocks".extraConfig = lib.mkAfter ''
      import common

      redir /.well-known/host-meta https://social.routing.rocks{uri}
      redir /.well-known/webfinger https://social.routing.rocks{uri}
    '';

    services.caddy.virtualHosts."social.routing.rocks".extraConfig = ''
      import common

      reverse_proxy * 127.0.0.1:3000

      encode gzip
    '';

    services.restic.backups.mastodon = {
      initialize = true;
      paths = [
        "/var/lib/containers/storage/volumes/mastodon_system-data/_data/"
        "/var/lib/containers/storage/volumes/mastodon_redis-data/_data/dump.rdb"
        "/data/backup/mastodon"
      ];
      pruneOpts = [
        "--keep-daily 7"
      ];
    };
  };
}
