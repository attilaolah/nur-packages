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
        pythonEnv = pkgs.python316.withPackages (ps:
          with ps; [
            # keep-sorted start
            pexpect
            pytest
            # keep-sorted end
          ]);
        # Python-based tools can prepend their own interpreter to PATH in subprocesses.
        shellHook = ''
          export NUR_PYTHON=${pythonEnv}/bin/python
        '';
        ciTools = with pkgs; [
          # Place the Python environment before tools which propagate another Python.
          pythonEnv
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
          python316Packages.pyupgrade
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
            inherit shellHook;
          };

          default = pkgs.mkShell {
            inherit shellHook;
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
          (import ./default.nix {inherit pkgs;});
      };
    };
}
