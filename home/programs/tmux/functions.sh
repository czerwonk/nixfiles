# has to work in both bash and zsh

# renames the window of the current pane, taking the name literally: tmux would
# expand formats like #{...} or #(command) and drop a trailing semicolon
_tmux_rename_window() {
  local name="${1//\#/##}"
  [[ "$name" == *";" ]] && name="${name%;}\\;"
  tmux rename-window -t "$TMUX_PANE" -- "$name"
}

# prints automatic-rename (0 or 1) and name of the window, for _tmux_restore_window_name
_tmux_window_state() {
  # -u: without a UTF-8 locale tmux would replace icons with _
  tmux -u display-message -p -t "$TMUX_PANE" '#{automatic-rename} #{window_name}'
}

# _tmux_restore_window_name <temporary name> <state>
_tmux_restore_window_name() {
  local current="$(_tmux_window_state)"

  # keep the name if the window was renamed in the meantime
  [[ "${current#* }" == "$1" ]] || return 0

  _tmux_rename_window "${2#* }"

  # rename-window turns automatic-rename off for the window
  if [[ "${2%% *}" == "1" ]]; then
    tmux set-option -w -t "$TMUX_PANE" automatic-rename on
  fi
}
