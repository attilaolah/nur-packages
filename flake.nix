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

      perSystem = {pkgs, ...}: let
        ciTools = with pkgs; [
          # keep-sorted start
          alejandra
          bash
          committed
          coreutils
          git
          deadnix
          gnugrep
          keep-sorted
          markdownlint-cli2
          prettier
          prek
          pyright
          ruff
          shellcheck
          pyupgrade
          statix
          taplo
          ty
          yamllint
          zizmor
          # keep-sorted end

          (python316.withPackages (ps:
            with ps; [
              # keep-sorted start
              pytest
              pexpect
              # keep-sorted end
            ]))
        ];
      in {
        formatter = pkgs.alejandra;

        devShells = {
          ci = pkgs.mkShell {
            buildInputs = ciTools;
          };

          default = pkgs.mkShell {
            buildInputs =
              ciTools
              ++ (with pkgs; [
                gh
                gh-actions-lock
                nvfetcher
              ]);
          };
        };

        packages =
          nixpkgs.lib.filterAttrs
          (_: nixpkgs.lib.isDerivation)
          (import ./default.nix {inherit pkgs;});
      };
    };
}
