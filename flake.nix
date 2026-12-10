# flake.nix
# nix-desktop-shells — ready-made Wayland desktop environments as one NixOS
# module: pick a shell and a compositor, get a bootable session.
{
  description = "Ready-made Wayland desktop environments (Hyprland/Niri/Sway/Mango + a shell) as a NixOS module";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # The shells that are not in nixpkgs. Each follows our nixpkgs so one system
    # has one set of packages.
    caelestia-shell = {
      url = "github:caelestia-dots/shell";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    zesis = {
      url = "github:zesis-shell/zesis";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    colorshell = {
      url = "github:retrozinndev/colorshell";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
    matshell = {
      url = "github:Neurarian/matshell";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      home-manager,
      ...
    }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
    in
    {
      # Import this in a NixOS configuration, then set desktopShells.*.
      # home-manager must itself be a NixOS module of that configuration.
      nixosModules.default = import ./modules/prebuilt.nix inputs;
      nixosModules.prebuilt = self.nixosModules.default;

      formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.nixfmt-rfc-style);

      devShells = forAllSystems (system: {
        default = nixpkgs.legacyPackages.${system}.mkShell {
          packages = [ nixpkgs.legacyPackages.${system}.nixfmt-rfc-style ];
        };
      });
    };
}
