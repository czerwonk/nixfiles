zshaddhistory() {
  emulate -L zsh

  # exclude failed commands
  whence ${${(z)1}[1]} >/dev/null || return 2

  # exclude multiline commands
  [[ "$1" == *$'\n'*$'\n'* ]] && return 1

  # exclude inline secret env vars (VAR=value command)
  [[ "$1" =~ "^[A-Za-z_]*(_)?(PASSWORD|SECRET|TOKEN|KEY|API|AUTH|CREDENTIAL)[A-Za-z_]*=" ]] && return 1

  # exclude secrets
  [[ "$1" =~ "(Bearer |-----BEGIN)" ]] && return 1

  # exclude defined list of commands
  if ! [[ "$1" =~ "(^( |git commit |git c |cd |# |export ))" ]] ; then
    print -sr -- "${1%%$'\n'}"
    fc -p
  else
    return 1
  fi
}

# prints the host from ssh arguments, nothing if there is none
_ssh_host() {
  emulate -L zsh
  setopt extended_glob

  while [[ "$1" == -* ]]; do
    if [[ "$1" == "--" ]]; then
      shift
      break
    fi
    # options which take their value from the next argument (e.g. -p 22, -vp 22)
    [[ "$1" == -[46AaCfGgKkMNnqsTtVvXxYy]#[BbcDEeFIiJLlmOoPpQRSWw] ]] && shift
    (( $# )) && shift
  done

  local host="$1"
  if [[ "$host" == ssh://* ]]; then
    host="${${host#ssh://}%%/*}"
    host="${host%:<->}"
  fi
  print -r -- "${host##*@}"
}

# renames the window of the current pane, taking the name literally: tmux would
# expand formats like #{...} or #(command) and drop a trailing semicolon
_tmux_rename_window() {
  local name="${1//\#/##}"
  [[ "$name" == *";" ]] && name="${name%;}\\;"
  tmux rename-window -t "$TMUX_PANE" -- "$name"
}

# tmux
ssh() {
  local host name old_name old_auto

  if [[ -n "$TMUX_PANE" && "$(ps -p $(ps -p $$ -o ppid=) -o comm= | cut -c 1-4)" = "tmux" ]]; then
    host=$(_ssh_host "$@")
  fi

  if [[ -z "$host" ]]; then
    command ssh "$@"
    return
  fi

  name="$host"
  # only shorten long names, IPv4 addresses (max. 15 characters) stay complete
  if (( ${#name} > 20 )); then
    name=$(print -r -- "$host" | cut -d '.' -f 1-3)
  fi
  # marks remote windows (nerd font: nf-md-ssh)
  name="󰒍 $name"

  # -u: without a UTF-8 locale tmux would replace the icon with _
  old_name=$(tmux -u display-message -p -t "$TMUX_PANE" '#{window_name}')
  old_auto=$(tmux display-message -p -t "$TMUX_PANE" '#{automatic-rename}')
  _tmux_rename_window "$name"

  # always: also restore the name when ssh is aborted with Ctrl-C
  {
    command ssh "$@"
  } always {
    # keep the name if the window was renamed in the meantime
    if [[ "$(tmux -u display-message -p -t "$TMUX_PANE" '#{window_name}')" = "$name" ]]; then
      _tmux_rename_window "$old_name"
      # rename-window turns automatic-rename off for the window
      [[ "$old_auto" = "1" ]] && tmux set-option -w -t "$TMUX_PANE" automatic-rename on
    fi
  }
}
