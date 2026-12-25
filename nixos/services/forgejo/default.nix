{
  pkgs,
  lib,
  config,
  ...
}:

with lib;

let
  cfg = config.my.services.forgejo;
  image = "codeberg.org/forgejo/forgejo:17.0.5-rootless@sha256:721c0b67b67233cb5055ecd9203867aeb96a55d6a40b9011636649ee709ca9c9";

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
