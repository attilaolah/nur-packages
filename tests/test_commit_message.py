"""
Integration tests for the commit-message hook.

SPDX-FileCopyrightText: 2026 Attila Oláh
SPDX-License-Identifier: MIT
"""

import os
import shutil
from pathlib import Path

import pytest

from tests.process import Result, run

ROOT = Path(__file__).resolve().parents[1]
CONFIG = ROOT / ".committed.toml"


def run_hook(message_file: Path, env: dict[str, str] | None = None) -> Result:
    """
    Run the actual commit-message hook on the supplied file.

    Returns:
        The exit status and combined output.
    """
    return run(
        ROOT,
        "prek",
        "run",
        "committed",
        "--stage",
        "commit-msg",
        "--commit-msg-filename",
        str(message_file),
        env=env,
        check=False,
    )


@pytest.mark.parametrize(
    ("message", "expected"),
    [
        ("feat: add a feature", 0),
        ("build(scope)!: change the build", 0),
        ("fixup! feat: add a feature", 0),
        ("wip: feat: add a feature", 1),
        ("missing type", 1),
        ("invalid: add a feature", 1),
        ("Merge branch main", 1),
    ],
)
def test_commit_message(message: str, expected: int, tmp_path: Path) -> None:
    """Validate accepted and rejected messages through the hook."""
    message_file = tmp_path / "commit message with spaces"
    message_file.write_text(message + "\n")
    result = run_hook(message_file)
    assert (result.returncode == 0) == (expected == 0), result.output


def test_hook_uses_staged_configuration(tmp_path: Path) -> None:
    """The hook reads the staged configuration without altering the worktree."""
    index = tmp_path / "index"
    git_index = run(ROOT, "git", "rev-parse", "--git-path", "index").output.strip()
    shutil.copyfile(ROOT / git_index, index)
    env = os.environ.copy()
    env["GIT_INDEX_FILE"] = str(index)
    original = CONFIG.read_text()
    staged = original.replace('  "feat",\n', "")
    assert staged != original
    staged_file = tmp_path / "staged config"
    staged_file.write_text(staged, encoding="utf-8")
    blob = run(ROOT, "git", "hash-object", "-w", str(staged_file)).output.strip()
    run(
        ROOT,
        "git",
        "update-index",
        "--cacheinfo",
        "100644",
        blob,
        ".committed.toml",
        env=env,
    )
    message_file = tmp_path / "message"
    message_file.write_text("feat: add a feature\n")
    result = run_hook(message_file, env)
    assert result.returncode != 0, result.output
    assert "Disallowed type `feat`" in result.output
    assert CONFIG.read_text() == original
    message_file.write_text("fix: repair a feature\n")
    result = run_hook(message_file, env)
    assert result.returncode == 0, result.output
    assert CONFIG.read_text() == original


def test_missing_message_fails(tmp_path: Path) -> None:
    """A missing message file fails the hook."""
    result = run_hook(tmp_path / "missing")
    assert result.returncode != 0
