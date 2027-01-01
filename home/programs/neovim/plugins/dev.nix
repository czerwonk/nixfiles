{
  pkgs,
  lib,
  config,
  util,
  ...
}:

with lib;

{
  options = {
    programs.neovim.withCoding = mkOption {
      type = types.bool;
      default = false;
    };
  };

  config = mkIf config.programs.neovim.withCoding {
    programs.neovim = {
      initLua = lib.mkAfter ''
        ${builtins.readFile ./lua/lsp.lua}
        ${util.readDirString ./lua/lsp}
      '';
      plugins = with pkgs.vimPlugins; [
        {
          plugin = conform-nvim;
          type = "lua";
          config = builtins.readFile ./lua/conform.lua;
        }
        {
          plugin = SchemaStore-nvim;
        }
      ];
      extraPackages = with pkgs; [
        bash-language-server
        dockerfile-language-server
        helm-ls
        lua-language-server
        marksman
        nil
        nixfmt
        prettierd
        shfmt
        stylua
        terraform-ls
        vscode-langservers-extracted
        yaml-language-server
      ];
    };
  };
}
