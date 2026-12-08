{
  pkgs,
  lib,
  config,
  ...
}:

with lib;

let
  cfg = config.programs.tmux;
  tv = config.programs.television;

in
{
  imports = [
    ./sesh.nix
  ];

  options = {
    programs.tmux.position = mkOption {
      type = types.str;
      default = "top";
    };

    programs.tmux.theme.enable = mkOption {
      type = types.bool;
      default = true;
    };
  };

  config = {
    programs.tmux = {
      enable = mkDefault true;
      shortcut = mkDefault "a";
      shell = getExe pkgs.zsh;
      terminal = mkDefault "screen-256color";
      keyMode = "vi";
      escapeTime = 1;
      baseIndex = 1;
      clock24 = true;
      historyLimit = 10000;
      mouse = mkDefault false;
      newSession = true;
      plugins = with pkgs.tmuxPlugins; [
        vim-tmux-navigator
      ];
      extraConfig = ''
        set -g renumber-windows on
        set-option -g allow-rename off
        set-option -g automatic-rename off
        set -g detach-on-destroy off

        bind C-l send-keys 'C-l'
        bind-key -n M-S-Left swap-window -d -t -1
        bind-key -n M-S-Right swap-window -d -t +1

        set -s set-clipboard external

        set-option -g status-position ${cfg.position}
        set-option -g window-style 'fg=default,bg=colour234'
        set-option -g window-active-style 'fg=default,bg=colour234'
        set-option -g pane-border-style 'fg=colour242,bg=colour234'
        set-option -g pane-active-border-style 'fg=colour242,bg=colour234'

        set-option -g window-status-current-style default
        set-option -g popup-style default
        set-option -g popup-border-style default

        set -g bell-action other
        set -g monitor-bell on
        set -g visual-bell both
        set -g monitor-activity off
        set -g visual-activity off
        set -g visual-silence off

        # m / Alt+m: toggle activity tracking for this window (builds, tails)
        bind m {
          set -w monitor-activity
          display 'activity #{?#{monitor-activity},on,off}'
        }
        bind -n M-m {
          set -w monitor-activity
          display 'activity #{?#{monitor-activity},on,off}'
        }

        # M: mute/unmute bells for this window
        bind M {
          set -w monitor-bell
          display 'bell #{?#{monitor-bell},on,muted}'
        }

        # cycle through running sessions without prefix
        bind-key -n C-M-n switch-client -n
        bind-key -n C-M-p switch-client -p

        # toggle between the two most recent sessions; sesh last instead of
        # switch-client -l because the latter breaks once that session is killed
        bind-key -n C-M-l run-shell "sesh last"
        bind-key L run-shell "sesh last"
        ${optionalString tv.enable ''
          bind-key "${config.programs.sesh.tmuxKey}" display-popup -E -w 80% -h 70% -d '#{pane_current_path}' -T 'Sesh' tv sesh
        ''}

        bind-key Space if-shell -F '#{==:#{session_name},scratch}' {
          detach-client
        } {
          display-popup -d '#{pane_current_path}' -w 90% -h 90% -E "tmux new-session -A -s scratch"
        }
        bind-key t display-popup -E -w 90% -h 90% -d '#{pane_current_path}'

        ${optionalString (cfg.theme.enable) ''
          set -g @tmux_power_time_format '%H:%M'
          set -g @tmux_power_theme '#C0A36E'
          run-shell ${pkgs.tmuxPlugins.power-theme}/share/tmux-plugins/power/tmux-power.tmux
        ''}
      '';
    };

    programs.fzf = {
      tmux = {
        enableShellIntegration = true;
        shellIntegrationOptions = [ "-p" ];
      };
    };
  };
}
