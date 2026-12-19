{
  pkgs,
  lib,
  config,
  ...
}:

with lib;

let
  cfg = config.my.services.crowdsec;
  registerBouncer = pkgs.writeShellScript "crowdsec-register-bouncer" ''
    if ! /run/current-system/sw/bin/cscli bouncers list | ${lib.getExe pkgs.gnugrep} -q 'firewall-bouncer'; then
      /run/current-system/sw/bin/cscli bouncers add "firewall-bouncer" --key "$BOUNCER_API_KEY"
    fi
  '';

in
{
  options = {
    my.services.crowdsec = {
      enable = mkEnableOption "CrowSec Security Engine (including firewall-bouncer for nftables)";

      bouncerEnvironmentFile = mkOption {
        type = types.path;
        description = "Environment file with BOUNCER_API_KEY (used by the bouncer to communicate with the crowdsec engine), read at service start";
      };

      autoStart = mkOption {
        type = types.bool;
        default = true;
        description = "Wether to start crowdsec on boot";
      };

      metricsListenAddr = mkOption {
        type = types.str;
        default = "127.0.0.1";
        description = "Address to listen for metrics calls";
      };

      enableMitigation = mkOption {
        type = types.bool;
        default = true;
        description = "Wether to enabled crowdsec mitigation";
      };
    };
  };

  config = mkIf cfg.enable {
    services.crowdsec = {
      enable = true;
      settings = {
        acquisitions = [
          {
            source = "journalctl";
            journalctl_filter = [ "_SYSTEMD_UNIT=sshd.service" ];
            labels.type = "syslog";
          }
          {
            source = "journalctl";
            journalctl_filter = [ "-k" ];
            labels.type = "syslog";
          }
          {
            filenames = [ "/var/log/audit/*.log" ];
            labels.type = "auditd";
          }
        ];
        config = {
          # the reworked module defaults to /var/lib/crowdsec/data; keep the
          # pre-rework dir so the existing sqlite DB (machines, bouncers) is used
          config_paths.data_dir = "/var/lib/crowdsec/state";
          api = {
            # keep the pre-rework location so existing machine credentials stay valid
            client.credentials_path = "/var/lib/crowdsec/local_api_credentials.yaml";
            server = {
              enable = true;
              listen_uri = "127.0.0.1:8000";
            };
          };
          prometheus = {
            listen_addr = cfg.metricsListenAddr;
          };
        };
      };
    };

    systemd.services.crowdsec = {
      wantedBy = mkIf (!cfg.autoStart) (lib.mkForce [ ]);
      serviceConfig = {
        ExecStartPre = lib.mkIf (cfg.enableMitigation) [ registerBouncer ];
        EnvironmentFile = lib.mkIf (cfg.enableMitigation) cfg.bouncerEnvironmentFile;
        # user.max_user_namespaces is set to 0 by the server hardening profile
        # (security.allowUserNamespaces = false), which makes systemd fail to
        # set up PrivateUsers with ENOSPC ("No space left on device").
        PrivateUsers = lib.mkForce false;
      };
    };

    users.users.crowdsec.extraGroups = [ "audit" ];
  };
}
