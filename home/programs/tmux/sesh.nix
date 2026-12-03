{ lib, config, ... }:

with lib;

let
  cfg = config.programs.sesh;
  tv = config.programs.television;

  connect = name: ''run-shell "sesh connect ${name}"'';

  # a session name binds the root key directly; an attribute set opens a key
  # table named after the root key (C-M-w -> sesh-C-M-w), so keys can be reused
  # behind different root keys; the table shows its keys in the status line, as
  # nothing else indicates that tmux waits for the next key
  rootBindings =
    rootKey: target:
    if isString target then
      "bind-key -n ${rootKey} ${connect target}"
    else
      concatStringsSep "\n" (
        [
          ''bind-key -n ${rootKey} switch-client -T sesh-${rootKey} \; display-message "sesh: ${concatStringsSep " " (attrNames target)}"''
        ]
        ++ mapAttrsToList (key: name: ''bind-key -T sesh-${rootKey} "${key}" ${connect name}'') target
      );
in
{
  options.programs.sesh.sessionKeys = mkOption {
    type = types.attrsOf (types.either types.str (types.attrsOf types.str));
    default = { };
    example = {
      "C-M-h" = "home";
      "C-M-w".w = "work";
    };
    description = ''
      tmux root key (e.g. "C-M-h") to either a sesh session name, which the key
      connects to directly, or an attribute set of key to session name, which
      the key opens as a key table. Other modules (e.g. the private repo) add
      their own keys; a key bound twice fails the evaluation.
    '';
  };

  config = {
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
            name = "home";
            path = "~/.nixfiles";
            startup_command = "nvim-tmux .";
          }
        ];
      };
      sessionKeys."C-M-h" = "home";
    };

    # sesh connect attaches to a running session or creates it from the config;
    # mkAfter keeps the bindings last so later config can't override them
    programs.tmux.extraConfig = mkAfter (
      concatStringsSep "\n" (mapAttrsToList rootBindings cfg.sessionKeys)
    );

    home.shellAliases = mkIf tv.enable {
      s = "tv sesh";
    };

    xdg.configFile."television/cable/sesh.toml" = mkIf tv.enable {
      source = "${tv.package}/share/cable/unix/sesh.toml";
    };
  };
}
