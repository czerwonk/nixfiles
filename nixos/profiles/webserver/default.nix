{ config, lib, ... }:

let
  logDir = config.services.caddy.logDir;

in
{
  # Same access log files as the NixOS default, but group-readable for log processors
  options.services.caddy.virtualHosts = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule (
        { config, ... }:
        {
          logFormat = lib.mkDefault ''
            output file ${logDir}/access-${lib.replaceStrings [ "/" " " ] [ "_" "_" ] config.hostName}.log {
              mode 0640
            }
          '';
        }
      )
    );
  };

  config.networking.firewall.allowedTCPPorts = [
    80
    443
  ];

  config.services.caddy = {
    enable = true;
    adapter = "caddyfile";
    # Caddy defaults to P-256 keys for ACME certificates
    globalConfig = ''
      key_type p384
    '';
    extraConfig = lib.mkBefore ''
      (common) {
        header /* {
          -Server
        }
      }

      (private) {
        import common

        @blocked not remote_ip 2001:678:1e0::/48
        abort @blocked
      }

      (cloudflare_only) {
        @not_cloudflare not remote_ip 173.245.48.0/20 103.21.244.0/22 103.22.200.0/22 103.31.4.0/22 141.101.64.0/18 108.162.192.0/18 190.93.240.0/20 188.114.96.0/20 197.234.240.0/22 198.41.128.0/17 162.158.0.0/15 104.16.0.0/13 104.24.0.0/14 172.64.0.0/13 131.0.72.0/22 2400:cb00::/32 2606:4700::/32 2803:f800::/32 2405:b500::/32 2405:8100::/32 2a06:98c0::/29 2c0f:f248::/32
        abort @not_cloudflare
      }

      (cloudflare_headers) {
        header_up X-Real-IP {http.request.header.CF-Connecting-IP}
        header_up X-Forwarded-For {http.request.header.CF-Connecting-IP}
      }
    '';
  };
}
