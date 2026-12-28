{
  description = "NixOS configuration with modules and profiles";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    trilium-notes = {
      url = "github:TriliumNext/Trilium/v0.109.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixvim = {
      url = "github:nix-community/nixvim/nixos-26.11";
    };

    opengym = {
      # url = "github:DuarteSantos8/openGym?dir=contrib/nix";
      url = "git+file:///home/gus/Projects/openGym?dir=contrib/nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        home-manager.follows = "home-manager";
      };
    };

    lanzaboote = {
      url = "github:nix-community/lanzaboote";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    chroncal = {
      url = "github:DouglasdeMoura/chroncal";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    agenix = {
      url = "github:ryantm/agenix/main";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    gaze = {
      url = "github:GunduLabs/gaze/v0.5.1";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{ ... }:
    let
      inherit (lib.my)
        mkHosts
        mkOverlays
        mkPkgs
        mkProfiles
        mkSecrets
        ;

      user = "gus";
      userFullName = "Gustavo Magalhães";
      system = "x86_64-linux";

      # I can put extra data here
      extraArgs = {
        inherit
          user
          userFullName
          secrets
          ;
        configDir = ./config;
      };

      lib = inputs.nixpkgs.lib.extend (
        self: _super:
        import ./lib (
          {
            inherit
              inputs
              nixosConfigurations
              profiles
              pkgs
              secrets
              ;
            lib = self;
          }
          // extraArgs
        )
      );

      extraPackages = { system, ... }:{
        agenix = inputs.agenix.packages.${system}.default;
        spicetify = inputs.spicetify-nix.legacyPackages.${system};
        chroncal = inputs.chroncal.packages.${system}.default;
        unstable = import inputs.nixpkgs-unstable {
          inherit system;
          config.allowUnfree = true;
        };
      };

      overlays = (mkOverlays ./overlays) // {
        extraPkgs = _self: _super: (extraPackages { system = _super.stdenv.hostPlatform.system; });
      } // {

      };
      pkgs = mkPkgs system overlays;

      nixosConfigurations = mkHosts ./hosts {
        inherit extraArgs overlays;
        systems.four = "aarch64-linux";
        extraModules = [
          # inputs.home-manager.nixosModules.home-manager
          # {
          #   home-manager = {
          #     useGlobalPkgs = true;
          #     useUserPackages = true;
          #     backupFileExtension = "backup";
          #     extraSpecialArgs = { inherit inputs; } // extraArgs;
          #   };
          # }
        ];
      };
      profiles = mkProfiles ./profiles;
      secrets = mkSecrets ./secrets;
    in
    {
      inherit nixosConfigurations lib overlays;
    };
}
