{ pkgs, lib, ... }:

let
  # $HOME is an empty tmpfs inside the sandbox and only these paths are mounted into it, so
  # credentials of newly installed tools stay hidden without maintaining a deny list. Writes to
  # other paths in $HOME succeed but are discarded when the session ends.
  readOnlyHomePaths = [
    # other repositories, for lookups
    "Projects"
    # shell config for Claude's shell snapshot (~/.profile stays hidden: not needed here)
    ".zshrc"
    ".zshenv"
    # git identity, ssh signing and push (keys live on YubiKeys, reached via the agent socket)
    ".config/git"
    ".ssh/config"
    ".ssh/known_hosts"
    ".gnupg/gpg.conf"
    ".gnupg/gpg-agent.conf"
    ".gnupg/pubring.kbx"
    ".gnupg/trustdb.gpg"
    # tool config
    ".config/nix"
    ".config/containers"
    ".config/go"
    # worktree-path points into the repo (.worktrees/); without it wt falls back to a read-only sibling dir
    ".config/worktrunk"
    ".rustup"
    # openspec profile/delivery, so `openspec init/update` inside the sandbox matches the one outside
    ".config/openspec"
    # read-only, so no executables can be planted
    ".cargo/bin"
    "go/bin"
    # registry logins stay usable on purpose (~/.docker/config.json is bound filtered, see below)
    ".npmrc"
    ".cargo/credentials.toml"
  ];
  # Tool caches, backed by sandbox-only copies: the host uses its caches without verifying them,
  # so writes to the real ones could run code outside the sandbox.
  # ~/.claude and ~/.claude.json are bound separately because the sandbox must not start without them.
  sandboxStateDir = "$HOME/.local/state/claude-sandbox";
  writableHomePaths = [
    ".cache"
    "go/pkg"
    ".cargo/registry"
    ".cargo/git"
    ".ansible"
  ];
  # Only these runtime dirs are reachable: the gpg/ssh agent for git push/signing and registry
  # logins. Everything else in $XDG_RUNTIME_DIR would allow running commands outside the sandbox
  # (systemd --user, tmux, nvim) or reading secrets (session bus, keyring).
  runtimeDirs = [
    "gnupg"
    "containers"
  ];

  podmanUser = "claude-podman";
  podmanSocket = "/run/${podmanUser}/podman.sock";
  setfacl = lib.getExe' pkgs.acl "setfacl";
  getfacl = lib.getExe' pkgs.acl "getfacl";

  claude-code-bwrapped = pkgs.writeShellScriptBin "claude" ''
    # Bind the whole repository, not only the current directory, so .git stays writable
    # when claude is started in a subdirectory.
    workdir="$(${lib.getExe pkgs.git} rev-parse --show-toplevel 2>/dev/null || pwd)"

    extra=()

    mkdir -p ${lib.concatMapStringsSep " " (path: "\"${sandboxStateDir}/${path}\"") writableHomePaths}

    # Git runs hooks and config-defined commands (core.hooksPath, core.fsmonitor, core.sshCommand)
    # outside the sandbox the next time I use git in this repo, so both stay read-only. The hooks
    # directory is created first, otherwise it could be created inside the sandbox.
    if [ -d "$workdir/.git" ]; then
      mkdir -p "$workdir/.git/hooks"
      extra+=(--ro-bind "$workdir/.git/hooks" "$workdir/.git/hooks")
      [ -f "$workdir/.git/config" ] && extra+=(--ro-bind "$workdir/.git/config" "$workdir/.git/config")
    fi

    # Rootless podman can't run inside bwrap (no /sys/fs/cgroup, single-ID user namespace,
    # NoNewPrivs blocks newuidmap), so podman runs in remote mode against a rootless user without
    # access to $HOME. Only the API socket is bound; every podman call is reviewed.
    if [ -S "${podmanSocket}" ] && [ -w "${podmanSocket}" ]; then
      # Bind mounts need the podman user to reach the repository: traverse-only above it,
      # read-write inside (once, with default ACLs for new files). Symlinks are skipped, so the
      # grant can't reach their targets.
      case "$workdir" in
        "$HOME"/*)
          dir="$(dirname "$workdir")"
          while :; do
            ${setfacl} -m "u:${podmanUser}:x" "$dir"
            [ "$dir" = "$HOME" ] && break
            dir="$(dirname "$dir")"
          done
          if ! ${getfacl} -p --omit-header "$workdir" | grep -q '^default:user:${podmanUser}:'; then
            echo "claude: granting ${podmanUser} access to $workdir" >&2
            find "$workdir" ! -type l -exec ${setfacl} -m "u:${podmanUser}:rwX" {} + || true
            find "$workdir" -type d -exec ${setfacl} -m "d:u:${podmanUser}:rwX,d:u:$USER:rwX" {} + || true
          fi
          ;;
      esac
      extra+=(--bind "${podmanSocket}" "${podmanSocket}" --setenv CONTAINER_HOST "unix://${podmanSocket}")
    fi

    # Credential helpers (e.g. gcloud) need host state the sandbox hides, and a failing helper
    # breaks every pull or build, not only those of its registry. Static logins stay; the filtered
    # copy is passed through a pipe, so it never lands on disk.
    if [ -f "$HOME/.docker/config.json" ]; then
      exec 3< <(${lib.getExe pkgs.jq} 'del(.credHelpers, .credsStore)' "$HOME/.docker/config.json")
      extra+=(--ro-bind-data 3 "$HOME/.docker/config.json")
    fi

    # The Wayland socket enables pasting images (Claude Code reads them via wl-paste). Accepted
    # trade-off: clients can read the clipboard (data-control) and open windows, but unlike X11
    # they can't log keys or inject input into other windows.
    if [ -n "''${WAYLAND_DISPLAY:-}" ] && [ -S "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" ]; then
      extra+=(--ro-bind "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY")
    fi

    # /tmp and $XDG_RUNTIME_DIR are private (host sockets like X11 or systemd --user would allow
    # escaping). Order matters: later binds override earlier ones, so the workdir (possibly inside
    # ~/Projects) comes after the read-only paths and the git read-only paths come last.
    # A private PID namespace hides host processes; secrets exported in the calling shell are dropped.
    exec ${lib.getExe pkgs.bubblewrap} --unshare-pid \
                                  --die-with-parent \
                                  --unsetenv SOPS_AGE_KEY \
                                  --unsetenv BW_SESSION \
                                  --ro-bind /usr /usr \
                                  --ro-bind /nix /nix \
                                  --ro-bind /bin /bin \
                                  --ro-bind /etc /etc \
                                  --ro-bind /run/current-system/sw/bin /run/current-system/sw/bin \
                                  --tmpfs "$HOME" \
                                  --tmpfs /tmp \
                                  ${
                                    lib.concatMapStrings (path: "--ro-bind-try \"$HOME/${path}\" \"$HOME/${path}\" ") readOnlyHomePaths
                                  }\
                                  --bind "$HOME/.claude" "$HOME/.claude" \
                                  --bind "$HOME/.claude.json" "$HOME/.claude.json" \
                                  ${
                                    lib.concatMapStrings (
                                      path: "--bind \"${sandboxStateDir}/${path}\" \"$HOME/${path}\" "
                                    ) writableHomePaths
                                  }\
                                  --bind "$workdir" "$workdir" \
                                  --tmpfs "$XDG_RUNTIME_DIR" \
                                  ${
                                    lib.concatMapStrings (
                                      dir: "--bind-try \"$XDG_RUNTIME_DIR/${dir}\" \"$XDG_RUNTIME_DIR/${dir}\" "
                                    ) runtimeDirs
                                  }\
                                  --proc /proc \
                                  --dev /dev \
                                  "''${extra[@]}" \
      ${lib.getExe pkgs.claude-code} "$@"
  '';

  skills = import ./command-prompts.nix;
in
{
  imports = [
    (import ./rules { configDir = ".claude"; })
  ];

  home = {
    packages = [
      claude-code-bwrapped
    ];
  };

  # Permissions and hooks live in /etc/claude-code/managed-settings.json (see managed-settings.nix),
  # only UI preferences stay here: ~/.claude is writable for the agent.
  home.file = {
    ".claude/settings.json".text = builtins.toJSON {
      editorMode = "vim";
      tui = "fullscreen";
    };
  }
  // lib.mapAttrs' (
    name: skill:
    lib.nameValuePair ".claude/skills/${name}/SKILL.md" {
      text = ''
        ---
        name: ${name}
        description: ${skill.description}
        disable-model-invocation: true
        ---
        ${skill.prompt}
      '';
    }
  ) skills;

  programs.worktrunk.claudeCodeIntegration.enable = true;
}
