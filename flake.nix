{
  description = "aditya's flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";

    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };

    import-tree.url = "github:vic/import-tree";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    pano-scrobbler = {
      url = "github:kawaiiDango/pano-scrobbler-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    helium = {
      url = "github:oxcl/nix-flake-helium-browser";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    antigravity-nix = {
      url = "github:jacopone/antigravity-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    wrangler = {
      url = "github:emrldnix/wrangler";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    claude-code.url = "github:sadjow/claude-code-nix";
  };

  outputs =
    {
      nixpkgs,
      home-manager,
      helium,
      flake-parts,
      ...
    }@inputs:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [ "x86_64-linux" ];

      perSystem =
        { pkgs, ... }:
        {
          # `nix fmt` (no args) formats the whole tree via PRJ_ROOT; `nix fmt <paths>`
          # forwards straight to nixfmt, which doesn't recurse into directories itself.
          formatter = pkgs.writeShellApplication {
            name = "fmt";
            runtimeInputs = [
              pkgs.nixfmt
              pkgs.findutils
            ];
            text = ''
              if [ "$#" -eq 0 ]; then
                find "''${PRJ_ROOT:-.}" -name '*.nix' -print0 | xargs -0 --no-run-if-empty nixfmt
              else
                nixfmt "$@"
              fi
            '';
          };
          devShells.default = pkgs.mkShellNoCC {
            packages = [
              pkgs.nixd
              pkgs.nixfmt
            ];
          };
        };

      flake.nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs; };
        modules = [
          ./configuration.nix
          home-manager.nixosModules.home-manager
          helium.nixosModules.default
          ./secrets/secrets.nix
        ];
      };
    };
}
