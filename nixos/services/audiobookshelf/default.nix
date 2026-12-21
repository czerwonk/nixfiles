{
  lib,
  config,
  ...
}:

with lib;

let
  cfg = config.my.services.audiobookshelf;
  image = "ghcr.io/advplyr/audiobookshelf:2.39.0@sha256:2a75a62a6f03133ec03a9464f925269fb97c9ccc2d044a469641d79297cf10ed";

in
{
  options = {
    my.services.audiobookshelf = {
      enable = mkEnableOption "Audio Book Shelf";

      audiobookDir = mkOption {
        description = "Local path to data directory containing audio files";
        type = types.str;
        default = "/data/media/Audiobooks";
      };
    };
  };

  config = mkIf cfg.enable {
    virtualisation.oci-containers.containers = {
      audiobookshelf = {
        inherit image;

        autoStart = true;
        user = "1000";

        environment = {
          TZ = "Europe/Berlin";
          PORT = "13378";
          AUDIOBOOKSHELF_UID = "1000";
          AUDIOBOOKSHELF_GID = "1000";
        };

        ports = [ "127.0.0.1:13378:13378" ];

        volumes = [
          "${cfg.audiobookDir}:/audiobooks:ro"
          "audiobookshelf_config:/config"
          "audiobookshelf_metadata:/metadata"
        ];
      };
    };

    services.caddy.virtualHosts."audiobooks.routing.rocks".extraConfig = ''
      import private

      reverse_proxy * 127.0.0.1:13378
    '';

    services.restic.backups.audiobookshelf = {
      initialize = true;
      paths = [
        "/var/lib/containers/storage/volumes/audiobookshelf_config"
        "/var/lib/containers/storage/volumes/audiobookshelf_metadata"
      ];
      pruneOpts = [
        "--keep-daily 7"
      ];
    };
  };
}
