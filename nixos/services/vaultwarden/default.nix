{
  pkgs,
  lib,
  config,
  ...
}:

with lib;

let
  cfg = config.my.services.vaultwarden;
  image = "vaultwarden/server:1.37.5-alpine@sha256:bbe684a02d6b0db54256ff88eac9754f4519284a7b26314afc241fd7d0918191";

in
{
  options = {
    my.services.vaultwarden = {
      enable = mkEnableOption "Vaultwarden";

      yubico_client_id = mkOption {
        type = types.str;
        description = "Client ID to use with Yubico API";
      };

      environmentFile = mkOption {
        type = types.path;
        description = "Environment file with ADMIN_TOKEN and YUBICO_SECRET_KEY, read at container start";
      };
    };
  };

  config = mkIf cfg.enable {
    virtualisation.oci-containers.containers = {
      vaultwarden = {
        inherit image;

        autoStart = true;
        user = "1000:1000";

        environment = {
          PUID = "1000";
          PGID = "1000";
          TZ = "Europe/Berlin";
          ROCKET_PORT = "8085";
          DOMAIN = "https://vaultwarden.routing.rocks";
          YUBICO_CLIENT_ID = cfg.yubico_client_id;
          SIGNUPS_ALLOWED = "false";
          INVITATIONS_ALLOWED = "false";
          EMAIL_CHANGE_ALLOWED = "false";
        };
        environmentFiles = [ cfg.environmentFile ];

        ports = [
          "127.0.0.1:8085:8085"
        ];

        volumes = [
          "vaultwarden-data:/data"
        ];
      };
    };

    services.caddy.virtualHosts."vaultwarden.routing.rocks".extraConfig = ''
      import private

      encode gzip

      reverse_proxy * 127.0.0.1:8085
    '';

    services.restic.backups.vaultwarden = {
      initialize = true;
      paths = [
        "/var/lib/containers/storage/volumes/vaultwarden-data"
      ];
      pruneOpts = [
        "--keep-daily 90"
      ];
    };
  };
}
