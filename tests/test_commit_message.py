import os
from pathlib import Path
import shutil
import subprocess

import pytest


ROOT = Path(__file__).resolve().parents[1]
CONFIG = ROOT / ".committed.toml"


def run_hook(message_file: Path, env: dict[str, str] | None = None) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        [
            "prek",
            "run",
            "committed",
            "--stage",
            "commit-msg",
            "--commit-msg-filename",
            str(message_file),
        ],
        cwd=ROOT,
        env=env,
        capture_output=True,
        text=True,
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
    message_file = tmp_path / "commit message with spaces"
    message_file.write_text(message + "\n")
    result = run_hook(message_file)
    assert (result.returncode == 0) == (expected == 0), result.stdout + result.stderr


def test_hook_uses_staged_configuration(tmp_path: Path) -> None:
    index = tmp_path / "index"
    git_index = subprocess.check_output(["git", "rev-parse", "--git-path", "index"], cwd=ROOT, text=True).strip()
    shutil.copyfile(ROOT / git_index, index)
    env = os.environ.copy()
    env["GIT_INDEX_FILE"] = str(index)
    original = CONFIG.read_text()
    staged = original.replace('  "feat",\n', "")
    assert staged != original
    blob = subprocess.check_output(["git", "hash-object", "-w", "--stdin"], cwd=ROOT, input=staged, text=True).strip()
    subprocess.run(
        ["git", "update-index", "--cacheinfo", "100644", blob, ".committed.toml"],
        cwd=ROOT,
        env=env,
        check=True,
    )
    message_file = tmp_path / "message"
    message_file.write_text("feat: add a feature\n")
    result = run_hook(message_file, env)
    assert result.returncode != 0, result.stdout + result.stderr
    assert "Disallowed type `feat`" in result.stdout + result.stderr
    assert CONFIG.read_text() == original
    message_file.write_text("fix: repair a feature\n")
    result = run_hook(message_file, env)
    assert result.returncode == 0, result.stdout + result.stderr
    assert CONFIG.read_text() == original


def test_missing_message_fails(tmp_path: Path) -> None:
    result = run_hook(tmp_path / "missing")
    assert result.returncode != 0
