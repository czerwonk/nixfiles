{ pkgs, lib, ... }:

{
  imports = [
    ./plugins
  ];

  programs.neovim = {
    enable = lib.mkDefault true;
    defaultEditor = true;
    vimdiffAlias = true;
    package = pkgs.neovim-unwrapped;
    withRuby = false;
    withPython3 = false;
    initLua = ''
      ${lib.readFile ./lua/options.lua}
      ${lib.readFile ./lua/keymap.lua}
      ${lib.readFile ./lua/conflict.lua}
      ${lib.readFile ./lua/autocmd.lua}
      ${lib.readFile ./lua/diagnostic.lua}
      ${lib.readFile ./lua/editorfile.lua}
      ${lib.readFile ./lua/abbrev.lua}
      ${lib.readFile ./lua/marks.lua}
      ${lib.readFile ./lua/folding.lua}
    '';
  };
}
