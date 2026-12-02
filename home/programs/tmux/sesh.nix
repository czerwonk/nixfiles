{ lib, config, ... }:

with lib;

let
  tv = config.programs.television;
in
{
  programs.sesh = {
    enable = true;
    tmuxKey = "s";
    # with television the picker is the tv sesh channel instead of fzf
    enableTmuxIntegration = !tv.enable;
    enableAlias = !tv.enable;
    settings = {
      blacklist = [ "scratch" ];
      sort_order = [
        "tmux"
        "config"
        "zoxide"
      ];
      session = [
        {
          name = "nix";
          path = "~/.nixfiles";
          startup_command = "nvim-tmux .";
        }
        {
          name = "work";
          path = "~";
        }
      ];
    };
  };

  home.shellAliases = mkIf tv.enable {
    s = "tv sesh";
  };

  xdg.configFile."television/cable/sesh.toml" = mkIf tv.enable {
    source = "${tv.package}/share/cable/unix/sesh.toml";
  };
}
