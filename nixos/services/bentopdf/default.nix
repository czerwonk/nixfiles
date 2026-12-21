{
  pkgs,
  lib,
  config,
  ...
}:

with lib;

let
  cfg = config.my.services.bentopdf;
  image = "ghcr.io/alam00000/bentopdf-simple:v2.8.12@sha256:f96da8c4a347880b891d66aa2ebfa6b63f76277dafcfcdfa40c8e6b92c59ef44";

in
{
  options = {
    my.services.bentopdf = {
      enable = mkEnableOption "bentopdf";

      domain = mkOption {
        type = types.str;
        default = "pdf.routing.rocks";
        description = "The domain to use for bentopdf.";
      };
    };
  };

  config = mkIf cfg.enable {
    virtualisation.oci-containers.containers = {
      bentopdf = {
        inherit image;

        autoStart = true;
        user = "101:101";

        environment = {
          TZ = "Europe/Berlin";
        };

        ports = [
          "127.0.0.1:8088:8080"
        ];
      };
    };

    services.caddy.virtualHosts.${cfg.domain}.extraConfig = ''
      import private

      reverse_proxy * 127.0.0.1:8088
    '';
  };
}
