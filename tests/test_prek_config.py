"""Integration tests for the installed and individual hooks.

SPDX-FileCopyrightText: 2026 Attila Oláh
SPDX-License-Identifier: MIT
"""

import os
import shutil
import sys
import tomllib
from pathlib import Path

from tests.process import Result, clean_git_env, run

ROOT = Path(__file__).resolve().parents[1]


def _run(repo: Path, *args: str, check: bool = True, env: dict[str, str] | None = None) -> Result:
    """Run a command without inheriting Git-specific environment variables.

    Returns:
        The exit status and combined output.
    """
    return run(repo, *args, check=check, env=clean_git_env() if env is None else env)


def _make_repo(repo: Path) -> None:
    """Initialise an isolated repository with the actual hook configuration."""
    _run(repo, "git", "init", "-q")
    for key, value in (
        ("user.name", "Hook Test"),
        ("user.email", "hook-test@example.invalid"),
        ("commit.gpgsign", "false"),
        ("core.hooksPath", ".git/hooks"),
    ):
        _run(repo, "git", "config", key, value)
    for name in ("prek.toml", ".committed.toml", ".taplo.toml"):
        shutil.copy(ROOT / name, repo / name)
    (repo / "scripts").mkdir()
    shutil.copy(ROOT / "scripts/pyupgrade_check.sh", repo / "scripts/pyupgrade_check.sh")
    _run(repo, "git", "add", "prek.toml", ".committed.toml", ".taplo.toml", "scripts/pyupgrade_check.sh")
    _run(repo, "prek", "install")
    _run(repo, "git", "commit", "-m", "chore: initialise hook test")


def test_installed_hooks_enforce_stages(tmp_path: Path) -> None:
    """Installed hooks reject invalid staged files and commit messages."""
    _make_repo(tmp_path)
    (tmp_path / "tests").mkdir()
    (tmp_path / "tests/bad.txt").write_text("not a Python test\n")
    _run(tmp_path, "git", "add", "tests/bad.txt")
    result = _run(tmp_path, "git", "commit", "-m", "test: reject non-Python tests", check=False)
    assert result.returncode != 0
    assert "Files under tests/ must have a .py extension." in result.output

    _run(tmp_path, "git", "rm", "--cached", "tests/bad.txt")
    (tmp_path / "test.txt").write_text("valid file\n")
    _run(tmp_path, "git", "add", "test.txt")
    result = _run(tmp_path, "git", "commit", "-m", "not a conventional message", check=False)
    assert result.returncode != 0
    assert "committed" in result.output
    _run(tmp_path, "git", "commit", "-m", "test: accept conventional message")


def test_filename_hook_checks_basenames_and_symlinks(tmp_path: Path) -> None:
    """Reject dashed basenames outside pkgs/, including symlinks, but not directories."""
    _make_repo(tmp_path)
    for directory in ("nested", "dashed-directory", "pkgs", "pkgs_extra"):
        (tmp_path / directory).mkdir()
    for name in (
        "bad-name.txt",
        "nested/bad-name.txt",
        "good_name.txt",
        "dashed-directory/good_name.txt",
        "pkgs/bad-name.txt",
        "pkgs_extra/bad-name.txt",
    ):
        (tmp_path / name).write_text("content\n", encoding="utf-8")
    (tmp_path / "bad-link").symlink_to("good_name.txt")
    (tmp_path / "pkgs/bad-link").symlink_to("../good_name.txt")
    _run(
        tmp_path,
        "git",
        "add",
        "--",
        "bad-name.txt",
        "nested",
        "good_name.txt",
        "dashed-directory",
        "pkgs",
        "pkgs_extra",
        "bad-link",
    )

    for name in ("bad-name.txt", "nested/bad-name.txt", "pkgs_extra/bad-name.txt", "bad-link"):
        result = _run(tmp_path, "prek", "run", "deny-filename-pattern", "--files", name, check=False)
        assert result.returncode != 0, result.output
        assert name in result.output

    for name in ("good_name.txt", "dashed-directory/good_name.txt", "pkgs/bad-name.txt", "pkgs/bad-link"):
        result = _run(tmp_path, "prek", "run", "deny-filename-pattern", "--files", name, check=False)
        assert result.returncode == 0, result.output


def test_taplo_formats_prek_config(tmp_path: Path) -> None:
    """The TOML hook rewrites incorrectly formatted configuration."""
    _make_repo(tmp_path)
    config = tmp_path / "prek.toml"
    tomllib.loads(config.read_text())
    config.write_text(config.read_text().replace('repo = "local"', 'repo="local"'))
    result = _run(tmp_path, "prek", "run", "taplo-format", "--files", "prek.toml", check=False)
    assert result.returncode != 0, result.output
    assert 'repo = "local"' in config.read_text()
    _run(tmp_path, "taplo", "format", "--check", "prek.toml")


def test_keep_sorted_hook_checks_without_rewriting(tmp_path: Path) -> None:
    """The sorting hook reports unsorted sections without rewriting them."""
    _make_repo(tmp_path)
    config = tmp_path / "pyproject.toml"
    original = (ROOT / "pyproject.toml").read_text()
    unsorted = original.replace(
        '  "pexpect>=4.9.0",\n  "pytest>=9.1.1",',
        '  "pytest>=9.1.1",\n  "pexpect>=4.9.0",',
    )
    assert unsorted != original
    config.write_text(unsorted)
    _run(tmp_path, "git", "add", "pyproject.toml")
    result = _run(tmp_path, "prek", "run", "keep-sorted", "--files", "pyproject.toml", check=False)
    assert result.returncode != 0, result.output
    assert "These lines are out of order" in result.output
    assert config.read_text() == unsorted

    config.write_text(original)
    _run(tmp_path, "prek", "run", "keep-sorted", "--files", "pyproject.toml")
    _run(tmp_path, "taplo", "format", "--check", "pyproject.toml")


def test_keep_sorted_hook_checks_staged_nix_and_toml(tmp_path: Path) -> None:
    """Check staged marked sections, but ignore other file types and unmarked lines."""
    _make_repo(tmp_path)
    other = tmp_path / "other.txt"
    other.write_text("# keep-sorted start\nz\na\n# keep-sorted end\n")
    _run(tmp_path, "git", "add", other.name)
    result = _run(tmp_path, "prek", "run", "keep-sorted")
    assert "Skipped" in result.output

    for name, unsorted, sorted_content in (
        (
            "example.nix",
            (
                '{\n  values = [\n    # keep-sorted start\n    "z"\n    "a"\n    # keep-sorted end\n  ];\n'
                '  unmarked = [ "z" "a" ];\n}\n'
            ),
            (
                '{\n  values = [\n    # keep-sorted start\n    "a"\n    "z"\n    # keep-sorted end\n  ];\n'
                '  unmarked = [ "z" "a" ];\n}\n'
            ),
        ),
        (
            "example.toml",
            'values = [\n  # keep-sorted start\n  "z",\n  "a",\n  # keep-sorted end\n]\nunmarked = ["z", "a"]\n',
            'values = [\n  # keep-sorted start\n  "a",\n  "z",\n  # keep-sorted end\n]\nunmarked = ["z", "a"]\n',
        ),
    ):
        source = tmp_path / name
        source.write_text(unsorted)
        _run(tmp_path, "git", "add", name)
        result = _run(tmp_path, "prek", "run", "keep-sorted", check=False)
        assert result.returncode != 0, result.output
        assert "These lines are out of order" in result.output
        assert source.read_text() == unsorted

        source.write_text(sorted_content)
        _run(tmp_path, "git", "add", name)
        result = _run(tmp_path, "prek", "run", "keep-sorted")
        assert "Passed" in result.output
        assert source.read_text() == sorted_content


def test_ty_hook_checks_python_files(tmp_path: Path) -> None:
    """The ty hook checks assignments and resolves imports using the shell interpreter."""
    _make_repo(tmp_path)
    shutil.copy(ROOT / "pyproject.toml", tmp_path / "pyproject.toml")
    env = clean_git_env()
    # The Nix pytest wrapper can prepend its unwrapped Python to PATH.
    # Restore the environment interpreter without creating an invalid Python prefix.
    env["PATH"] = f"{Path(sys.executable).parent}{os.pathsep}{env['PATH']}"
    # Ensure the third-party import is found in the chosen environment itself.
    env.pop("PYTHONPATH", None)
    source = tmp_path / "type_error.py"
    source.write_text('import pexpect\n\nvalue: int = "not an integer"\n')
    _run(tmp_path, "git", "add", source.name)
    result = _run(tmp_path, "prek", "run", "ty", "--files", source.name, check=False, env=env)
    assert result.returncode != 0, result.output
    assert "invalid-assignment" in result.output
    assert "import-not-found" not in result.output, result.output

    source.write_text("import pexpect\n\nvalue: int = 1\n")
    _run(tmp_path, "prek", "run", "ty", "--files", source.name, env=env)

    source.write_text("import definitely_missing_ty_test_module\n")
    result = _run(tmp_path, "prek", "run", "ty", "--files", source.name, check=False, env=env)
    assert result.returncode != 0, result.output
    assert "import-not-found" in result.output


def test_pyupgrade_hook_checks_without_rewriting(tmp_path: Path) -> None:
    """Check Python 3.15 upgrades without changing the originals."""
    _make_repo(tmp_path)
    clean = tmp_path / "clean file.py"
    upgrade = tmp_path / "upgrade file.py"
    other = tmp_path / "other.txt"
    clean.write_text("value = 1\n", encoding="utf-8")
    original = "value = set((1, 2))\n"
    upgrade.write_text(original, encoding="utf-8")
    other.write_text(original, encoding="utf-8")
    _run(tmp_path, "git", "add", clean.name, upgrade.name, other.name)

    _run(tmp_path, "prek", "run", "pyupgrade", "--files", clean.name)
    result = _run(tmp_path, "prek", "run", "pyupgrade", "--files", other.name)
    assert "Skipped" in result.output
    result = _run(tmp_path, "prek", "run", "pyupgrade", "--files", clean.name, upgrade.name, check=False)
    assert result.returncode != 0, result.output
    assert upgrade.name in result.output
    assert upgrade.read_text(encoding="utf-8") == original
    assert clean.read_text(encoding="utf-8") == "value = 1\n"

    original = 'with open("data.txt", encoding="utf-8") as file:\n    data = file.read()\n'
    upgrade.write_text(original, encoding="utf-8")
    result = _run(tmp_path, "prek", "run", "pyupgrade", "--files", upgrade.name, check=False)
    assert result.returncode != 0, result.output
    assert upgrade.read_text(encoding="utf-8") == original

    original = "from typing import TYPE_CHECKING\n\nif TYPE_CHECKING:\n    pass\n"
    clean.write_text(original, encoding="utf-8")
    _run(tmp_path, "prek", "run", "pyupgrade", "--files", clean.name)
    assert clean.read_text(encoding="utf-8") == original


def test_pyupgrade_rewrites_type_checking_import_for_python_315(tmp_path: Path) -> None:
    """Test the actual upgrade of a guard around an annotation-only import."""
    source = tmp_path / "guard.py"
    original = (
        "from typing import TYPE_CHECKING\n\n"
        "if TYPE_CHECKING:\n"
        "    from pathlib import Path\n\n"
        "def use(path: Path) -> None:\n"
        "    pass\n"
    )
    source.write_text(original, encoding="utf-8")
    result = _run(tmp_path, "pyupgrade", "--py315-plus", source.name, check=False)
    assert result.returncode != 0, result.output
    upgraded = source.read_text(encoding="utf-8")
    assert "lazy from pathlib import Path" in upgraded
    assert "if TYPE_CHECKING:" not in upgraded

    _make_repo(tmp_path)
    source.write_text(original, encoding="utf-8")
    _run(tmp_path, "git", "add", source.name)
    result = _run(tmp_path, "prek", "run", "pyupgrade", "--files", source.name, check=False)
    assert result.returncode != 0, result.output
    assert source.read_text(encoding="utf-8") == original


def test_pyupgrade_runner_handles_errors_and_cleans_up(tmp_path: Path) -> None:
    """Report original paths, preserve files, and remove temporary copies on errors."""
    _make_repo(tmp_path)
    source = tmp_path / "-leading space.py"
    source.write_text("value = 1\n", encoding="utf-8")
    temp = tmp_path / "temporary files"
    temp.mkdir()
    bin_dir = tmp_path / "bin"
    bin_dir.mkdir()
    fake = bin_dir / "pyupgrade"
    fake.write_text("#!/bin/sh\nexit 42\n", encoding="utf-8")
    fake.chmod(0o755)
    env = clean_git_env()
    env["PATH"] = f"{bin_dir}{os.pathsep}{env['PATH']}"
    env["TMPDIR"] = str(temp)

    result = _run(tmp_path, "bash", "scripts/pyupgrade_check.sh", source.name, "missing file.py", check=False, env=env)
    assert result.returncode != 0, result.output
    assert f"pyupgrade failed or would change: {source.name}" in result.output
    assert "Could not copy: missing file.py" in result.output
    assert source.read_text(encoding="utf-8") == "value = 1\n"
    assert not list(temp.iterdir())


def test_shellcheck_hook_checks_shell_files(tmp_path: Path) -> None:
    """Check shell scripts by extension and shebang, but skip other files."""
    _make_repo(tmp_path)
    script = tmp_path / "bad script.sh"
    shebang = tmp_path / "bad-script"
    other = tmp_path / "other.txt"
    script.write_text("echo $variable\n", encoding="utf-8")
    shebang.write_text("#!/bin/sh\necho $variable\n", encoding="utf-8")
    shebang.chmod(0o755)
    other.write_text("echo $variable\n", encoding="utf-8")
    _run(tmp_path, "git", "add", script.name, shebang.name, other.name)

    for source in (script, shebang):
        result = _run(tmp_path, "prek", "run", "shellcheck", "--files", source.name, check=False)
        assert result.returncode != 0, result.output
        assert source.name in result.output
        assert "SC" in result.output
    result = _run(tmp_path, "prek", "run", "shellcheck", "--files", other.name)
    assert "Skipped" in result.output
    _run(tmp_path, "prek", "run", "shellcheck", "--files", "scripts/pyupgrade_check.sh")


def test_pyright_hook_checks_python_files(tmp_path: Path) -> None:
    """The pyright hook uses the shell interpreter and checks only Python files."""
    interpreter = _run(tmp_path, sys.executable, "-c", "import pytest; print(pytest.__file__)")
    assert interpreter.output.strip()
    bin_dir = tmp_path / "bin"
    bin_dir.mkdir()
    (bin_dir / "python").symlink_to(sys.executable)
    env = clean_git_env()
    env["PATH"] = f"{bin_dir}{os.pathsep}{env['PATH']}"
    _make_repo(tmp_path)
    source = tmp_path / "type error.py"
    source.write_text('import pytest\n\nvalue: int = "not an integer"\n')
    other = tmp_path / "not_python.txt"
    other.write_text('value: int = "not an integer"\n')
    _run(tmp_path, "git", "add", source.name, other.name)

    result = _run(tmp_path, "prek", "run", "pyright", "--files", other.name, env=env)
    assert "Skipped" in result.output

    result = _run(tmp_path, "prek", "run", "pyright", "--files", source.name, check=False, env=env)
    assert result.returncode != 0, result.output
    assert "reportAssignmentType" in result.output
    assert "reportMissingImports" not in result.output, result.output

    source.write_text("import pytest\n\nvalue: int = 1\n")
    result = _run(tmp_path, "prek", "run", "pyright", "--files", source.name, check=False, env=env)
    assert result.returncode == 0, result.output

    source.write_text("import definitely_missing_pyright_test_module\n")
    result = _run(tmp_path, "prek", "run", "pyright", "--files", source.name, check=False, env=env)
    assert result.returncode != 0, result.output
    assert "reportMissingImports" in result.output


def test_ruff_hook_checks_python_files(tmp_path: Path) -> None:
    """The Ruff hook honours project rules and skips non-Python files."""
    _make_repo(tmp_path)
    shutil.copy(ROOT / "pyproject.toml", tmp_path / "pyproject.toml")
    source = tmp_path / "bad_file.py"
    other = tmp_path / "not_python.txt"
    source.write_text("import os\n", encoding="utf-8")
    other.write_text("import os\n", encoding="utf-8")
    _run(tmp_path, "git", "add", source.name, other.name, "pyproject.toml")

    result = _run(tmp_path, "prek", "run", "ruff", "--files", other.name)
    assert "Skipped" in result.output
    result = _run(tmp_path, "prek", "run", "ruff", "--files", source.name, check=False)
    assert result.returncode != 0, result.output
    assert "missing-copyright-notice" in result.output

    (tmp_path / "__init__.py").write_text("", encoding="utf-8")
    source.write_text(
        '"""\nValid module.\n\nSPDX-FileCopyrightText: 2026 Attila Oláh\nSPDX-License-Identifier: MIT\n"""\n',
        encoding="utf-8",
    )
    result = _run(tmp_path, "prek", "run", "ruff", "--files", source.name, check=False)
    assert result.returncode != 0, result.output
    assert "multi-line-summary-first-line" in result.output

    source.write_text(
        '"""Valid module.\n\nSPDX-FileCopyrightText: 2026 Attila Oláh\nSPDX-License-Identifier: MIT\n"""\n',
        encoding="utf-8",
    )
    _run(tmp_path, "prek", "run", "ruff", "--files", source.name)
