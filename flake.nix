{
  description = "Daniel Brendgen-Czerwonk's Nix configuration";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";

    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager-unstable = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    nixos-hardware.url = "github:NixOS/nixos-hardware/master";

    impermanence.url = "github:nix-community/impermanence?ref=fa627f4c8b8e92f58f58a73d99ee4e1304e64eb2";

    nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=v0.8.0";

    private.url = "git+ssh://git@code.routing.rocks/daniel/nixfiles.private";

    routing-rocks-policy.url = "github:czerwonk/routing-rocks-policy-role";

    ansible-role = {
      url = "github:czerwonk/ansible-role";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    net-reduce = {
      url = "github:czerwonk/net-reduce";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    hakanai = {
      url = "github:czerwonk/hakanai?ref=v3.1.3";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs:
    let
      systemLib = import ./lib/system.nix {
        inherit inputs;
      };
      util = import ./lib/util.nix;

      system = "x86_64-linux";
      pkgs = import inputs.nixpkgs {
        inherit system;
        config = {
          allowUnfree = true;
        };
        # same `pkgs.unstable` as the NixOS overlay provides, so toolsets get one consistent argument
        overlays = [ (final: prev: { unstable = pkgs-unstable; }) ];
      };

      pkgs-unstable = import inputs.nixpkgs-unstable {
        inherit system;
        config = {
          allowUnfree = true;
        };
      };

    in
    {
      nixosConfigurations = {
        kyoto = systemLib.mkNixOSSystem {
          configName = "kyoto";
          inherit system;
          username = inputs.private.username { };
          extraModules = [
            inputs.private.nixosModule
            inputs.nixos-hardware.nixosModules.framework-13-7040-amd
          ];
          extraHomeModules = [
            inputs.private.home
            inputs.private.mauve.home
          ];
        };
        bb1-dus = systemLib.mkNixOSSystem {
          configName = "bb1-dus";
          inherit system;
          username = inputs.private.username { };
          extraModules = [
            inputs.private.nixosModule
            inputs.routing-rocks-policy.nixosModule
          ];
          extraHomeModules = [
            inputs.private.home
          ];
        };
        bb2-dus = systemLib.mkNixOSSystem {
          configName = "bb2-dus";
          inherit system;
          username = inputs.private.username { };
          extraModules = [
            inputs.private.nixosModule
            inputs.routing-rocks-policy.nixosModule
          ];
          extraHomeModules = [
            inputs.private.home
          ];
        };
        home1 = systemLib.mkNixOSSystem {
          configName = "home1";
          inherit system;
          username = inputs.private.username { };
          extraModules = [
            inputs.private.nixosModule
          ];
          extraHomeModules = [
            inputs.private.home
          ];
        };
        home2 = systemLib.mkNixOSSystem {
          configName = "home2";
          inherit system;
          username = inputs.private.username { };
          extraModules = [
            inputs.private.nixosModule
          ];
          extraHomeModules = [
            inputs.private.home
          ];
        };
        backup1-wup = systemLib.mkNixOSSystem {
          configName = "backup1-wup";
          inherit system;
          username = inputs.private.username { };
          extraModules = [
            inputs.private.nixosModule
            inputs.routing-rocks-policy.nixosModule
          ];
          extraHomeModules = [
            inputs.private.home
          ];
        };
        osaka = systemLib.mkNixOSSystem {
          configName = "osaka";
          inherit system;
          username = inputs.private.username { };
          extraModules = [
            inputs.private.nixosModule
          ];
          extraHomeModules = [
            inputs.private.home
            inputs.private.mauve.home
          ];
        };
        hakone = systemLib.mkNixOSSystem {
          configName = "hakone";
          inherit system;
          username = inputs.private.username { };
          extraModules = [
            inputs.private.nixosModule
          ];
          extraHomeModules = [
            inputs.private.home
            inputs.private.mauve.home
          ];
        };
        surf-vm = systemLib.mkNixOSSystem {
          configName = "surf-vm";
          inherit system;
          username = "user";
          extraModules = [ ];
          extraHomeModules = [ ];
        };
        iso-minimal = systemLib.mkISO {
          edition = "minimal";
          baseModule = "${inputs.nixpkgs}/nixos/modules/installer/cd-dvd/installation-cd-minimal.nix";
          extraModules = [
            inputs.private.nixosModule
          ];
          extraHomeModules = [
            inputs.private.home
          ];
        };
        iso-cosmic = systemLib.mkISO {
          edition = "cosmic";
          baseModule = "${inputs.nixpkgs}/nixos/modules/installer/cd-dvd/installation-cd-graphical-calamares-cosmic.nix";
          extraModules = [
            inputs.private.nixosModule
          ];
          extraHomeModules = [
            inputs.private.home
          ];
        };
        iso-pentest = systemLib.mkISO {
          edition = "pentest";
          baseModule = "${inputs.nixpkgs}/nixos/modules/installer/cd-dvd/installation-cd-graphical-calamares-cosmic.nix";
          extraModules = [
            inputs.private.nixosModule
          ];
          extraHomeModules = [
            inputs.private.home
          ];
        };
      };

      devShells.${system} = {
        debug = util.mkToolsetShell pkgs [ ./toolsets/debug.nix ];
        gstreamer = pkgs.mkShell {
          buildInputs = util.toolsetPackages pkgs [ ./toolsets/gstreamer.nix ];
        };
        java = util.mkToolsetShell pkgs [ ./toolsets/java.nix ];
        llm-convert = util.mkToolsetShell pkgs [ ./toolsets/llm-convert.nix ];
        pdf-merge = util.mkToolsetShell pkgs [ ./toolsets/pdf-merge.nix ];
        pentest-purple = util.mkToolsetShell pkgs [
          ./toolsets/pentest/red.nix
          ./toolsets/pentest/blue.nix
        ];
        pentest-red = util.mkToolsetShell pkgs [ ./toolsets/pentest/red.nix ];
        performance-disk = util.mkToolsetShell pkgs [ ./toolsets/performance/disk.nix ];
        photo = util.mkToolsetShell pkgs [ ./toolsets/photo ];
        photo-recovery = util.mkToolsetShell pkgs [ ./toolsets/photo/recovery.nix ];
        php = util.mkToolsetShell pkgs [ ./toolsets/php.nix ];
      };
    };
}
