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

      perSystem = {
        pkgs,
        system,
        ...
      }: let
        ciTools = with pkgs; [
          # Place the Python environment before tools which propagate another Python.
          ((python316.override {
              packageOverrides = final: _prev: {
                types-pexpect = final.callPackage ./pkgs/by-name/ty/types-pexpect/package.nix {
                  source = (pkgs.callPackage ./_sources/generated.nix {}).types-pexpect;
                };
              };
            }).withPackages (ps:
              with ps; [
                # keep-sorted start
                pexpect
                pytest
                pyupgrade
                types-pexpect
                # keep-sorted end
              ]))
          # keep-sorted start
          alejandra
          bash
          committed
          coreutils
          deadnix
          git
          gnugrep
          keep-sorted
          markdownlint-cli2
          prek
          prettier
          pyright
          ruff
          shellcheck
          statix
          taplo
          ty
          yamllint
          zizmor
          # keep-sorted end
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
                # keep-sorted start
                gh
                gh-actions-lock
                nvfetcher
                # keep-sorted end
              ]);
          };
        };

        packages =
          nixpkgs.lib.filterAttrs
          (_: nixpkgs.lib.isDerivation)
          (import ./default.nix {
            # Flake package outputs must opt in to unfree packages themselves.
            pkgs = import nixpkgs {
              inherit system;
              config.allowUnfree = true;
            };
          });
      };
    };
}
