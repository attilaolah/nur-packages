"""Check that the package keeps the original overlay's output layout.

SPDX-FileCopyrightText: 2026 Attila Oláh
SPDX-License-Identifier: MIT
"""

import os
from pathlib import Path

import pytest

from tests.process import run

ROOT = Path(__file__).resolve().parents[1]


@pytest.mark.skipif(
    os.environ.get("NUR_TEST_NIX_BUILDS") != "1",
    reason="Set NUR_TEST_NIX_BUILDS=1 to build and compare the theme",
)
def test_mocha_output_matches_source() -> None:
    """Compare every output file with the corresponding upstream theme."""

    def build(attribute: str) -> Path:
        result = run(ROOT, "nix", "build", f"path:{ROOT}#{attribute}", "--no-link", "--print-out-paths")
        return Path(result.output.strip().splitlines()[-1])

    output = build("catppuccin-fzf")
    source = build("catppuccin-fzf.src") / "themes" / "catppuccin-fzf-mocha.fish"
    assert output.is_dir() == source.is_dir()
    if source.is_file():
        assert output.read_bytes() == source.read_bytes()
    else:
        source_files = sorted(path.relative_to(source) for path in source.rglob("*") if path.is_file())
        output_files = sorted(path.relative_to(output) for path in output.rglob("*") if path.is_file())
        assert source_files
        assert output_files == source_files
        for path in source_files:
            assert (output / path).read_bytes() == (source / path).read_bytes()
