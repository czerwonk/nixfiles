{
  system,
  pkgs,
  lib,
  inputs,
  ...
}:

let
  pkgs-unstable = import inputs.nixpkgs-unstable {
    inherit system;
    config = {
      allowUnfree = true;
    };
  };
in
{
  nixpkgs.overlays = [
    (self: super: {
      unstable = pkgs-unstable;
    })
    (self: super: {
      ansible-role = inputs.ansible-role.packages.${system}.ansible-role;
      hakanai-cli = inputs.hakanai.packages.${system}.hakanai-cli;
      negpy = inputs.negpy.packages.${system}.default;
      net-reduce = inputs.net-reduce.packages.${system}.net-reduce;
      load-env-bw = import ../pkgs/load-env-bw { inherit pkgs lib; };
      load-env-age = import ../pkgs/load-env-age { inherit pkgs lib; };
    })
    (self: super: {
      claude-code = pkgs-unstable.claude-code;
      davinci-resolve-studio = pkgs-unstable.davinci-resolve-studio;
      home-assistant = pkgs-unstable.home-assistant;
      neovim-unwrapped = pkgs-unstable.neovim-unwrapped;
      # the stable wrapper expects nvim.desktop, neovim >= 0.13 ships org.neovim.nvim.desktop
      wrapNeovimUnstable = pkgs-unstable.wrapNeovimUnstable;
      ollama-rocm = pkgs-unstable.ollama-rocm;
      rocmPackages = pkgs-unstable.rocmPackages;
      termius = pkgs-unstable.termius;
      vimPlugins = pkgs-unstable.vimPlugins;
      zed-editor = pkgs-unstable.zed-editor;
    })
    (import ./gnome-extensions.nix)
    (import ./gnome-keyring.nix)
  ];
}
