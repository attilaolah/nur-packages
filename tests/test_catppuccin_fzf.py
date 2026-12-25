"""Verify the pinned upstream commit and its UTC package version.

SPDX-FileCopyrightText: 2026 Attila Oláh
SPDX-License-Identifier: MIT
"""

import hashlib
import json
from datetime import UTC, datetime
from pathlib import Path

from tests.process import run

ROOT = Path(__file__).resolve().parents[1]


def test_version_matches_upstream_commit() -> None:
    """Check an offline Git commit object against the source and evaluated version."""
    source = json.loads((ROOT / "_sources/generated.json").read_text(encoding="utf-8"))["catppuccin-fzf"]
    commit_path = ROOT / "pkgs/catppuccin-fzf/upstream-commit.txt"
    commit = commit_path.read_bytes()
    git_object = f"commit {len(commit)}\0".encode() + commit
    assert hashlib.sha1(git_object, usedforsecurity=False).hexdigest() == source["src"]["rev"]
    assert source["version"] == source["src"]["rev"]

    committer = next(line for line in commit.splitlines() if line.startswith(b"committer "))
    timestamp = int(committer.rsplit(b" ", 2)[-2])
    date = datetime.fromtimestamp(timestamp, UTC).date().isoformat()
    assert source["date"] == date

    result = run(ROOT, "nix", "eval", "--raw", f"path:{ROOT}#catppuccin-fzf.version")
    assert result.output.strip() == f"0-unstable-{date}"
