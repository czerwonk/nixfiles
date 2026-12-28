{
  pkgs,
  lib,
  config,
  ...
}:

with lib;

let
  cfg = config.my.scripts;
  git-pull-all = pkgs.writeShellScriptBin "git-pull-all" (builtins.readFile ./git-pull-all.sh);
  nvim-tmux = pkgs.writeShellScriptBin "nvim-tmux" ''
    ${builtins.readFile ../programs/tmux/functions.sh}

    is_nested() {
      [[ "$(tmux list-panes -t "$TMUX_PANE" -F '#{@nvim_tmux}')" == *1* ]]
    }

    if [[ -z $TMUX ]] || is_nested; then
      ${cfg.neovimExe} "$@"
      exit 0
    fi

    label="nvim"
    if [[ $# -eq 1 && -d "$1" ]]; then
      dir=$(CDPATH= cd -- "$1" && pwd)
      case "$dir" in
        "$HOME") label="~" ;;
        /) label="/" ;;
        *) label="''${dir##*/}" ;;
      esac
      if (( ''${#label} > 20 )); then
        label="''${label:0:19}…"
      fi
    fi
    name=" $label"
    window_state=$(_tmux_window_state)
    _tmux_rename_window "$name"
    tmux set-option -p -t "$TMUX_PANE" @nvim_tmux 1
    # use pane IDs, tmux may take a plain number for a window and hit its panes
    shell_pane=$(tmux split-window -t "$TMUX_PANE" -P -F '#{pane_id}')
    tmux resize-pane -t "$shell_pane" -y 10
    tmux select-pane -t "$TMUX_PANE"
    tmux resize-pane -Z -t "$TMUX_PANE"
    ${cfg.neovimExe} "$@"

    tmux set-option -pu -t "$TMUX_PANE" @nvim_tmux
    _tmux_restore_window_name "$name" "$window_state"

    # also ends this script, its own pane is one of those closed; fails
    # without closing anything if the shell pane is already gone
    tmux kill-pane -a -t "$shell_pane" 2>/dev/null
  '';

in
{
  options = {
    my.scripts.neovimExe = mkOption {
      type = types.str;
      default = "${lib.getExe config.programs.neovim.finalPackage}";
      description = "The neovim executable to use";
    };
  };

  config = {
    home = {
      packages = [
        git-pull-all
        nvim-tmux
      ];
      shellAliases = {
        vim = "${nvim-tmux}/bin/nvim-tmux";
      };
    };
  };
}
