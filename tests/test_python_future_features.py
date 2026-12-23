"""Detect Python features that warrant updating the source.

SPDX-FileCopyrightText: 2026 Attila Oláh
SPDX-License-Identifier: MIT
"""

import sys
from contextlib import suppress

import pytest


def test_sys_exit_constants_are_unavailable() -> None:
    """Prompt a source upgrade when Python gains exit status constants."""
    available = [name for name in ("EXIT_SUCCESS", "EXIT_FAILURE") if hasattr(sys, name)]
    assert not available, f"sys.{', sys.'.join(available)} available: update the source to use these constants"


def test_none_coalescing_is_unavailable() -> None:
    """Prompt a source review when Python gains None-coalescing syntax."""
    with suppress(SyntaxError):
        compile("None ?? 1", "<none-coalescing probe>", "eval")
        pytest.fail("Python supports ??: remove this test and review the source for coalescing opportunities")
