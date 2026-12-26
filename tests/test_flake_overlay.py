"""Check that the flake exposes overlays.default rather than top-level packages.

SPDX-FileCopyrightText: 2026 Attila Oláh
SPDX-License-Identifier: MIT
"""

import json
import shutil
from pathlib import Path

from tests.process import run

ROOT = Path(__file__).resolve().parents[1]


def test_flake_overlay_matches_nur_exports() -> None:
    """Flake exports overlays.default without packages, matching default.nix derivations."""
    expression = f"""
      let
        root = {json.dumps(str(ROOT))};
        flake = builtins.getFlake ("path:" + root);
        systems = builtins.attrNames flake.devShells;
        inspectSystem = system:
          let
            basePkgs = import flake.inputs.nixpkgs {{
              inherit system;
              config.allowUnfree = true;
            }};
            overlaidPkgs = import flake.inputs.nixpkgs {{
              inherit system;
              config.allowUnfree = true;
              overlays = [flake.overlays.default];
            }};
            nur = import (root + "/default.nix") {{ pkgs = basePkgs; }};
            topLevelNames = builtins.attrNames (
              basePkgs.lib.filterAttrs (_: basePkgs.lib.isDerivation) nur
            );
            pythonModuleNames = builtins.attrNames (
              basePkgs.lib.filterAttrs (_: basePkgs.lib.isDerivation) nur.python3Packages
            );
          in {{
            topLevelMatch = builtins.all
              (name: overlaidPkgs.${{name}}.drvPath == nur.${{name}}.drvPath)
              topLevelNames;
            pythonModulesMatch = builtins.all
              (name: overlaidPkgs.python3Packages.${{name}}.drvPath == nur.python3Packages.${{name}}.drvPath)
              pythonModuleNames;
            preservesPytest = basePkgs.lib.isDerivation overlaidPkgs.python3Packages.pytest;
            extendsPython316 = basePkgs.lib.isDerivation overlaidPkgs.python316Packages.types-pexpect;
          }};
      in {{
        packagesBySystem = builtins.mapAttrs (_: builtins.attrNames) (flake.packages or {{}});
        systems = builtins.listToAttrs (
          map (system: {{ name = system; value = inspectSystem system; }}) systems
        );
      }}
    """
    nix = shutil.which("nix")
    assert nix, "nix is required to evaluate flake overlays"
    result = run(
        ROOT,
        nix,
        "eval",
        "--extra-experimental-features",
        "nix-command flakes",
        "--impure",
        "--json",
        "--expr",
        expression,
        separate_stderr=True,
    )
    payload = json.loads(result.output)
    assert all(not exported for exported in payload["packagesBySystem"].values()), payload["packagesBySystem"]
    assert payload["systems"]
    for system, checks in payload["systems"].items():
        assert checks["topLevelMatch"], f"{system}: overlaid top-level derivations differ from default.nix"
        assert checks["pythonModulesMatch"], f"{system}: overlaid python3Packages derivations differ from default.nix"
        assert checks["preservesPytest"], f"{system}: overlay clobbered nixpkgs python3Packages"
        assert checks["extendsPython316"], f"{system}: overlay did not extend python316Packages"


def test_nur_no_pkgs_exposes_default_overlay() -> None:
    """Importing default.nix with pkgs = null exposes overlays.default for nurNoPkgs."""
    expression = f"""
      let
        root = {json.dumps(str(ROOT))};
        flake = builtins.getFlake ("path:" + root);
        nurNoPkgs = import (root + "/default.nix") {{ pkgs = null; }};
        system = builtins.head (builtins.attrNames flake.devShells);
        overlaidPkgs = import flake.inputs.nixpkgs {{
          inherit system;
          config.allowUnfree = true;
          overlays = [nurNoPkgs.overlays.default];
        }};
        flakeOverlaidPkgs = import flake.inputs.nixpkgs {{
          inherit system;
          config.allowUnfree = true;
          overlays = [flake.overlays.default];
        }};
      in {{
        onlyOverlays = builtins.attrNames nurNoPkgs == ["overlays"];
        matchesFlakeOverlay = overlaidPkgs.mcp-atlassian.drvPath == flakeOverlaidPkgs.mcp-atlassian.drvPath
          && overlaidPkgs.python3Packages.pypac.drvPath == flakeOverlaidPkgs.python3Packages.pypac.drvPath;
      }}
    """
    nix = shutil.which("nix")
    assert nix, "nix is required to evaluate default.nix without pkgs"
    result = run(
        ROOT,
        nix,
        "eval",
        "--extra-experimental-features",
        "nix-command flakes",
        "--impure",
        "--json",
        "--expr",
        expression,
        separate_stderr=True,
    )
    payload = json.loads(result.output)
    assert payload["onlyOverlays"] is True
    assert payload["matchesFlakeOverlay"] is True
