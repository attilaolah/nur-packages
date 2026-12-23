import os
from pathlib import Path
import shutil
import subprocess
import tomllib


ROOT = Path(__file__).resolve().parents[1]


def run(repo: Path, *args: str, check: bool = True) -> subprocess.CompletedProcess[str]:
    env = {key: value for key, value in os.environ.items() if not key.startswith("GIT_")}
    return subprocess.run(args, cwd=repo, env=env, check=check, capture_output=True, text=True)


def make_repo(repo: Path) -> None:
    run(repo, "git", "init", "-q")
    for key, value in (
        ("user.name", "Hook Test"),
        ("user.email", "hook-test@example.invalid"),
        ("commit.gpgsign", "false"),
        ("core.hooksPath", ".git/hooks"),
    ):
        run(repo, "git", "config", key, value)
    for name in ("prek.toml", ".committed.toml", ".taplo.toml"):
        shutil.copy(ROOT / name, repo / name)
    run(repo, "git", "add", "prek.toml", ".committed.toml", ".taplo.toml")
    run(repo, "prek", "install")
    run(repo, "git", "commit", "-m", "chore: initialise hook test")


def test_installed_hooks_enforce_stages(tmp_path: Path) -> None:
    make_repo(tmp_path)
    (tmp_path / "tests").mkdir()
    (tmp_path / "tests/bad.txt").write_text("not a Python test\n")
    run(tmp_path, "git", "add", "tests/bad.txt")
    result = run(tmp_path, "git", "commit", "-m", "test: reject non-Python tests", check=False)
    assert result.returncode != 0
    assert "Files under tests/ must have a .py extension." in result.stdout + result.stderr

    run(tmp_path, "git", "rm", "--cached", "tests/bad.txt")
    (tmp_path / "test.txt").write_text("valid file\n")
    run(tmp_path, "git", "add", "test.txt")
    result = run(tmp_path, "git", "commit", "-m", "not a conventional message", check=False)
    assert result.returncode != 0
    assert "committed" in result.stdout + result.stderr
    run(tmp_path, "git", "commit", "-m", "test: accept conventional message")


def test_taplo_formats_prek_config(tmp_path: Path) -> None:
    make_repo(tmp_path)
    config = tmp_path / "prek.toml"
    tomllib.loads(config.read_text())
    config.write_text(config.read_text().replace('repo = "local"', 'repo="local"'))
    result = run(tmp_path, "prek", "run", "taplo-format", "--files", "prek.toml", check=False)
    assert result.returncode != 0, result.stdout + result.stderr
    assert 'repo = "local"' in config.read_text()
    run(tmp_path, "taplo", "format", "--check", "prek.toml")


def test_keep_sorted_hook_checks_without_rewriting(tmp_path: Path) -> None:
    make_repo(tmp_path)
    config = tmp_path / "pyproject.toml"
    original = (ROOT / "pyproject.toml").read_text()
    unsorted = original.replace(
        '  "pytest-cov>=7.1.0",\n  "pytest>=9.1.1",',
        '  "pytest>=9.1.1",\n  "pytest-cov>=7.1.0",',
    )
    assert unsorted != original
    config.write_text(unsorted)
    run(tmp_path, "git", "add", "pyproject.toml")
    result = run(tmp_path, "prek", "run", "keep-sorted", "--files", "pyproject.toml", check=False)
    assert result.returncode != 0, result.stdout + result.stderr
    assert "These lines are out of order" in result.stdout + result.stderr
    assert config.read_text() == unsorted

    config.write_text(original)
    run(tmp_path, "prek", "run", "keep-sorted", "--files", "pyproject.toml")
    run(tmp_path, "taplo", "format", "--check", "pyproject.toml")


def test_ty_hook_checks_python_files(tmp_path: Path) -> None:
    make_repo(tmp_path)
    source = tmp_path / "type_error.py"
    source.write_text('value: int = "not an integer"\n')
    run(tmp_path, "git", "add", source.name)
    result = run(tmp_path, "prek", "run", "ty", "--files", source.name, check=False)
    assert result.returncode != 0, result.stdout + result.stderr
    assert "invalid-assignment" in result.stdout + result.stderr

    source.write_text("value: int = 1\n")
    run(tmp_path, "prek", "run", "ty", "--files", source.name)
