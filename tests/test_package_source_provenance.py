"""Check evaluated package source provenance across the supported platforms.

SPDX-FileCopyrightText: 2026 Attila Oláh
SPDX-License-Identifier: MIT
"""

import json
import shutil
from pathlib import Path
from typing import TypedDict

from tests.process import run
from tests.test_package_maintainers import package_names

ROOT = Path(__file__).resolve().parents[1]


class SourceProvenanceExport(TypedDict):
    """Evaluated source provenance for a single exported package attribute."""

    attribute: str
    isDerivation: bool
    hasSourceProvenance: bool


def source_provenance_errors(
    names: dict[str, str],
    results: dict[str, dict[str, list[SourceProvenanceExport]]],
) -> list[str]:
    """Report unexported expressions and evaluated packages missing valid source provenance.

    Returns:
        Descriptions of any package source provenance or coverage errors.
    """
    errors: list[str] = []
    for name, path in names.items():
        exports = [(system, value) for system, packages in results.items() for value in packages.get(name, [])]
        if not exports:
            errors.append(f"{path}: no exported package found on any supported system")
        for system, export in exports:
            if not export["isDerivation"]:
                errors.append(f"{path}: {system} {export['attribute']} is not a derivation")
            elif not export["hasSourceProvenance"]:
                errors.append(f"{path}: {system} {export['attribute']} is missing valid meta.sourceProvenance")
    return errors


def test_package_source_provenance() -> None:
    """Every local package export declares a non-empty list of valid source types."""
    names = package_names(ROOT / "pkgs")
    expression = f"""
      let
        root = {json.dumps(str(ROOT))};
        flake = builtins.getFlake root;
        systems = builtins.attrNames flake.devShells;
        names = builtins.fromJSON {json.dumps(json.dumps(list(names)))};
        inspectSystem = system:
          let
            pkgs = import flake.inputs.nixpkgs {{ inherit system; }};
            packages = import (root + "/default.nix") {{ inherit pkgs; }};
            validTypes = builtins.attrValues pkgs.lib.sourceTypes;
            inspect = attribute: package:
              let
                provenance = package.meta.sourceProvenance or null;
              in {{
                inherit attribute;
                isDerivation = pkgs.lib.isDerivation package;
                hasSourceProvenance = pkgs.lib.isDerivation package
                  && builtins.isList provenance
                  && provenance != []
                  && builtins.all (sourceType: builtins.elem sourceType validTypes) provenance;
              }};
            inspectName = name:
              (pkgs.lib.optional (builtins.hasAttr name packages)
                (inspect name packages.${{name}}))
              ++ (pkgs.lib.optional (builtins.hasAttr name packages.python3Packages)
                (inspect ("python3Packages." + name) packages.python3Packages.${{name}}));
          in builtins.listToAttrs (map (name: {{ inherit name; value = inspectName name; }}) names);
      in builtins.listToAttrs (map (system: {{ name = system; value = inspectSystem system; }}) systems)
    """
    nix = shutil.which("nix")
    assert nix, "nix is required to evaluate package source provenance"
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
    errors = source_provenance_errors(names, json.loads(result.output))
    assert not errors, "\n".join(errors)


def test_source_provenance_errors() -> None:
    """Missing provenance, exports and non-packages are reported separately."""
    names = {
        "missing": "by-name/mi/missing/package.nix",
        "absent": "by-name/ab/absent/package.nix",
        "invalid": "by-name/in/invalid/package.nix",
    }
    results: dict[str, dict[str, list[SourceProvenanceExport]]] = {
        "x86_64-linux": {
            "missing": [{"attribute": "missing", "isDerivation": True, "hasSourceProvenance": False}],
            "invalid": [{"attribute": "invalid", "isDerivation": False, "hasSourceProvenance": False}],
        },
    }
    assert source_provenance_errors(names, results) == [
        "by-name/mi/missing/package.nix: x86_64-linux missing is missing valid meta.sourceProvenance",
        "by-name/ab/absent/package.nix: no exported package found on any supported system",
        "by-name/in/invalid/package.nix: x86_64-linux invalid is not a derivation",
    ]
