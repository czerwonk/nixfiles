{
  pkgs,
  lib,
  config,
  ...
}:

with lib;

let
  cfg = config.my.services.nordvpn;
  image = "ghcr.io/bubuntux/nordvpn@sha256:ac521b5a8d1387780d812a0ed46dd23aa3ee5e47d6d9f9eace39213ea1f56509";

in
{
  options = {
    my.services.nordvpn = {
      enable = mkEnableOption "NordVPN traffic routing";

      environmentFile = mkOption {
        type = types.path;
        description = "Environment file with TOKEN (to start the VPN connection), read at container start";
      };

      country = mkOption {
        type = types.str;
        description = "Country to use for the VPN connection";
      };

      interface = mkOption {
        type = types.str;
        description = "Name of the bridge";
      };

      ip = mkOption {
        type = types.str;
        description = "IP address of the nordvpn container";
      };

      gateway = mkOption {
        type = types.str;
        description = "IP address of the gateway";
      };

      subnet = mkOption {
        type = types.str;
        description = "Local subnet";
      };
    };
  };

  config = mkIf cfg.enable {

    boot.kernelModules = [
      "iptables"
    ];

    systemd.services.podman-create-nordvpn-net = {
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
      wantedBy = [ "podman-nordvpn.service" ];
      path = [ pkgs.podman ];
      script = ''
        podman network exists nordvpn || podman network create nordvpn --interface-name=${cfg.interface} --gateway=${cfg.gateway} --subnet=${cfg.subnet}
      '';
    };

    virtualisation.oci-containers.containers = {
      nordvpn = {
        inherit image;

        autoStart = true;
        extraOptions = [
          "--network=nordvpn"
          "--cap-add=NET_ADMIN,NET_RAW"
          "--ip=${cfg.ip}"
        ];

        environment = {
          CONNECT = "${cfg.country}";
          TECHNOLOGY = "NordLynx";
          NET_LOCAL = "${cfg.subnet}";
        };
        environmentFiles = [ cfg.environmentFile ];
      };
    };
  };
}
