{
  pkgs,
  lib,
  config,
  ...
}:

with lib;

let
  cfg = config.my.services.netdata;
  streamConfigDir = "/run/netdata-stream";
  streamConfigTemplate = pkgs.writeText "stream.conf" ''
    [stream]
      enabled = ${if cfg.receiver then "no" else "yes"}
      destination = netdata.routing.rocks
      api key = ''${NETDATA_STREAM_API_KEY}
    ${optionalString (cfg.receiver) ''

      [''${NETDATA_STREAM_API_KEY}]
        enabled = yes
        allow from = 2001:678:1e0:*
        default memory mode = dbengine
    ''}
  '';

in
{
  options = {
    my.services.netdata.enable = mkEnableOption "Netdata Monitoring";

    my.services.netdata.receiver = mkOption {
      type = types.bool;
      default = false;
      description = "Wether the node should receive metrics from other nodes";
    };

    my.services.netdata.streamEnvironmentFile = mkOption {
      type = types.path;
      description = "Environment file with NETDATA_STREAM_API_KEY, read at service start";
    };
  };

  config = mkIf cfg.enable {
    services.netdata = {
      enable = true;
      config = mkIf (!cfg.receiver) {
        global = {
          "memory mode" = "none";
        };
        web = {
          mode = "none";
          "accept a streaming request every seconds" = 0;
        };
      };
      configDir."stream.conf" = "${streamConfigDir}/stream.conf";
    };

    # Renders the stream config with the API key at runtime, keeping the key out of the Nix store.
    systemd.services.netdata-stream-config = {
      description = "Netdata stream configuration";
      before = [ "netdata.service" ];
      requiredBy = [ "netdata.service" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        EnvironmentFile = cfg.streamEnvironmentFile;
        Group = config.services.netdata.group;
        UMask = "0027";
        RuntimeDirectory = baseNameOf streamConfigDir;
        RuntimeDirectoryMode = "0750";
        ExecStart = "${lib.getExe pkgs.envsubst} -no-unset -no-empty -i ${streamConfigTemplate} -o ${streamConfigDir}/stream.conf";

        ProtectSystem = "strict";
        ProtectHome = true;
        PrivateTmp = true;
        PrivateNetwork = true;
        NoNewPrivileges = true;
      };
    };

    services.caddy.virtualHosts."netdata.routing.rocks" = mkIf cfg.receiver {
      extraConfig = ''
        import private

        reverse_proxy * 127.0.0.1:19999
      '';
    };
  };
}
