{ pkgs, ... }:

{
  programs.neovim = {
    plugins = with pkgs.vimPlugins; [
      {
        plugin = (
          nvim-treesitter.withPlugins (
            p: with p; [
              bash
              cmake
              c
              c_sharp
              css
              diff
              dockerfile
              git_rebase
              gitcommit
              go
              gomod
              hcl
              html
              http
              ini
              java
              jinja
              jinja_inline
              json
              jsonnet
              latex
              lua
              make
              markdown
              markdown_inline
              nix
              perl
              php
              proto
              python
              regex
              ruby
              rust
              sql
              terraform
              typescript
              toml
              xml
              yaml
            ]
          )
        );
        type = "lua";
        config = builtins.readFile ./lua/treesitter.lua;
      }
      {
        plugin = rainbow-delimiters-nvim;
      }
    ];
  };
}
