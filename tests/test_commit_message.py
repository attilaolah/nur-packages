import os
from pathlib import Path
import subprocess

import pytest


ROOT = Path(__file__).resolve().parents[1]
HOOK = ROOT / "scripts" / "check-commit-message.sh"
GIT_DIR = subprocess.check_output(
    ["git", "rev-parse", "--absolute-git-dir"], cwd=ROOT, text=True
).strip()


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
def test_commit_message(message, expected, tmp_path):
    message_file = tmp_path / "commit message with spaces"
    message_file.write_text(message + "\n")
    env = os.environ.copy()
    env.update(GIT_DIR=GIT_DIR, GIT_WORK_TREE=str(ROOT), TMPDIR=str(tmp_path))
    result = subprocess.run(
        ["bash", str(HOOK), str(message_file)], cwd=ROOT, env=env, capture_output=True, text=True
    )
    assert result.returncode == expected, result.stdout + result.stderr


def test_temporary_directory_inside_repository_is_rejected(tmp_path):
    message_file = tmp_path / "message"
    message_file.write_text("feat: add a feature\n")
    env = os.environ.copy()
    env["TMPDIR"] = str(ROOT)
    result = subprocess.run(
        ["bash", str(HOOK), str(message_file)], cwd=ROOT, env=env, capture_output=True, text=True
    )
    assert result.returncode != 0
    assert "Temporary directory is inside a Git repository" in result.stderr


def test_missing_message_fails(tmp_path):
    result = subprocess.run(
        ["bash", str(HOOK), str(tmp_path / "missing")], cwd=ROOT, capture_output=True, text=True
    )
    assert result.returncode != 0
    assert "Missing commit message file" in result.stderr
