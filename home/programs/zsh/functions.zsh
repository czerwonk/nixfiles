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

# tmux
ssh() {
  local host name window_state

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
  # marks remote windows (nerd font: nf-md-server_network)
  name="󰒍 $name"

  window_state=$(_tmux_window_state)
  _tmux_rename_window "$name"

  # always: also restore the name when ssh is aborted with Ctrl-C
  {
    command ssh "$@"
  } always {
    _tmux_restore_window_name "$name" "$window_state"
  }
}
