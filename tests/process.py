"""
Run commands used by hook integration tests.

SPDX-FileCopyrightText: 2026 Attila Oláh
SPDX-License-Identifier: MIT
"""

import os
from typing import TYPE_CHECKING, NamedTuple

import pexpect
from pexpect.popen_spawn import PopenSpawn

if TYPE_CHECKING:
    from pathlib import Path


class Result(NamedTuple):
    """The exit status and combined output of a command."""

    returncode: int
    output: str


def run(
    repo: Path,
    *args: str,
    check: bool = True,
    env: dict[str, str] | None = None,
) -> Result:
    """
    Run an argument vector with a bounded wait and capture its output.

    Returns:
        The exit status and combined output.

    Raises:
        AssertionError: If the command fails and checking is enabled.
        TypeError: If the command output is not text.
    """
    child = PopenSpawn(list(args), cwd=str(repo), env=env, encoding="utf-8", timeout=60)
    try:
        child.sendeof()
        child.expect(pexpect.EOF)
        output = child.before
        if not isinstance(output, str):
            message = "Expected text output from command"
            raise TypeError(message)
        returncode = child.proc.wait(timeout=60)
    finally:
        if child.proc.poll() is None:
            child.proc.kill()
            child.proc.wait(timeout=60)
    result = Result(returncode, output)
    if check and returncode != 0:
        message = f"Command {args!r} failed with status {returncode}:\n{output}"
        raise AssertionError(message)
    return result


def clean_git_env() -> dict[str, str]:
    """
    Keep test repositories independent of the caller's Git environment.

    Returns:
        A copy of the environment without Git-specific variables.
    """
    return {key: value for key, value in os.environ.items() if not key.startswith("GIT_")}
