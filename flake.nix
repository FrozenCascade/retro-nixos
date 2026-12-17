{
  description = "frozen's NixOS config";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    stylix = {
      url = "github:nix-community/stylix/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Secure Boot (modules/system/secure-boot.nix)
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.1.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    gruvbox-plus = {
      url = "github:FrozenCascade/gruvbox-plus-personal";
      flake = false;
    };
    cobalt = {
      url = "git+https://git.gianmarco.gg/gianmarco/cobalt";
      flake = false;
    };

    # Spotify with Spicetify (modules/applications/media.nix), and its Gruvbox theme
    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    gruvify = {
      url = "github:Skaytacium/Gruvify";
      flake = false;
    };
  };

  outputs =
    {
      nixpkgs,
      home-manager,
      stylix,
      ...
    }@inputs:
    let
      # One machine: `host` is its folder under hosts/, and modules (and the home modules) can read it
      mkHost =
        host:
        nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          specialArgs = { inherit inputs host; };

          modules = [
            ./hosts/${host}
            home-manager.nixosModules.home-manager
            stylix.nixosModules.stylix
          ];
        };
    in
    {
      # `nix fmt` formats every .nix file
      formatter.x86_64-linux =
        let
          pkgs = nixpkgs.legacyPackages.x86_64-linux;
        in
        pkgs.writeShellApplication {
          name = "nixfmt-repo";
          runtimeInputs = [
            pkgs.nixfmt
            pkgs.findutils
          ];
          text = ''
            if [ $# -eq 0 ] || [ "$1" = "." ]; then
              find . -name '*.nix' -not -path './.git/*' -print0 | xargs -0 nixfmt
            else
              nixfmt "$@"
            fi
          '';
        };

      # One entry per machine. The name before = is what `nixos-rebuild --flake .#name` takes, the value is the
      # folder under hosts/. `nixos` stays the laptop's name so the usual command keeps working.
      nixosConfigurations = builtins.mapAttrs (_: host: mkHost host) {
        nixos = "elitebook";
        desktop = "desktop";
      };
    };
}
