# System part of the home-manager profile `agentic-coding`: rules and security settings live in
# /etc so the agent can't change them from inside its sandbox (unlike files in ~/.claude).
{
  pkgs,
  lib,
  config,
  username,
  ...
}:

let
  profileDir = ../../../home/profiles/agentic-coding;
  podmanUser = "claude-podman";
  podmanSocketDir = "/run/${podmanUser}";
in
{
  environment.etc = {
    "claude-code/managed-settings.json".text = builtins.toJSON (
      import (profileDir + "/managed-settings.nix") { inherit pkgs lib; }
    );
    "claude-code/CLAUDE.md".source = profileDir + "/rules/agent-rules.md";
  };

  # Podman API for sandboxes, run by a separate rootless user: the API can mount anything its user
  # can read, so it must not run as my user.
  users.users.${podmanUser} = {
    # rootless podman needs subuid/subgid ranges and a systemd user manager (linger)
    isNormalUser = true;
    autoSubUidGidRange = true;
    linger = true;
    group = podmanUser;
    home = "/var/lib/${podmanUser}";
    createHome = true;
    shell = "${pkgs.shadow}/bin/nologin";
  };
  users.groups.${podmanUser}.members = [ username ];

  # /run/user/<uid> is private to its user; this directory is reachable through the group.
  systemd.tmpfiles.rules = [
    "d ${podmanSocketDir} 0750 ${podmanUser} ${podmanUser} -"
  ];

  # User units are installed for every user, ConditionUser limits them to the podman user.
  systemd.user.sockets.podman-claude = {
    description = "Podman API socket for sandboxed agents";
    wantedBy = [ "sockets.target" ];
    unitConfig.ConditionUser = podmanUser;
    socketConfig = {
      ListenStream = "${podmanSocketDir}/podman.sock";
      SocketMode = "0660";
    };
  };

  # Same settings as the upstream podman.service, which requires podman.socket.
  systemd.user.services.podman-claude = {
    description = "Podman API service for sandboxed agents";
    requires = [ "podman-claude.socket" ];
    after = [ "podman-claude.socket" ];
    unitConfig.ConditionUser = podmanUser;
    # NixOS sets PATH for its user units; rootless podman needs the setuid newuidmap/newgidmap
    path = [ "/run/wrappers" ];
    serviceConfig = {
      Type = "exec";
      Delegate = true;
      KillMode = "process";
      ExecStart = "${lib.getExe config.virtualisation.podman.package} --log-level=info system service";
    };
  };
}
