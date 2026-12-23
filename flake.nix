{
  description = "Attila's NUR packages";

  inputs = {
    nixpkgs.url = "nixpkgs/nixos-unstable";
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
  };

  outputs = inputs @ {
    flake-parts,
    nixpkgs,
    ...
  }:
    flake-parts.lib.mkFlake {inherit inputs;} {
      systems = [
        "x86_64-linux"
        "aarch64-darwin"
      ];

      perSystem = {pkgs, ...}: {
        formatter = pkgs.alejandra;

        devShells.default = pkgs.mkShell {
          buildInputs = with pkgs; [
            deadnix
            gh
            gh-actions-lock
            nvfetcher
            prek
            statix
            zizmor
          ];
        };

        packages =
          nixpkgs.lib.filterAttrs
          (_: nixpkgs.lib.isDerivation)
          (import ./default.nix {inherit pkgs;});
      };
    };
}
