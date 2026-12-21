{
  pkgs,
  lib,
  config,
  ...
}:

with lib;

let
  cfg = config.my.services.forgejo;
  image = "codeberg.org/forgejo/forgejo:17.0.4-rootless@sha256:c983feb402213102f5e07dc75df515722ec6f43dc4bef2416cee34d49a699cf7";

in
{
  options = {
    my.services.forgejo = {
      enable = mkEnableOption "forgejo";
    };
  };

  config = mkIf cfg.enable {
    systemd.services.podman-create-forgejo-net = {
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
      wantedBy = [ "podman-forgejo.service" ];
      path = [ pkgs.podman ];
      script = ''
        podman network exists forgejo || podman network create forgejo --ipv6
      '';
    };

    virtualisation.oci-containers.containers = {
      forgejo = {
        inherit image;

        autoStart = true;
        extraOptions = [
          "--network=forgejo"
        ];
        user = "1000:1000";

        environment = {
          TZ = "Europe/Berlin";
        };

        ports = [
          "127.0.0.1:3003:3000"
          "22:2222"
        ];

        volumes = [
          "forgejo-data:/var/lib/gitea"
        ];
      };
    };

    services.caddy.virtualHosts."code.routing.rocks".extraConfig = ''
      import private

      reverse_proxy * 127.0.0.1:3003
    '';

    services.restic.backups.forgejo = {
      initialize = true;
      paths = [
        "/var/lib/containers/storage/volumes/forgejo-data/_data/"
      ];
      pruneOpts = [
        "--keep-daily 7"
      ];
    };
  };
}
