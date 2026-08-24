"""Network isolation guard — Constitution Principle IV.

Blocks all non-loopback network connections in the test suite by default.
This prevents tests from silently hitting live endpoints, costing money,
and becoming non-deterministic.

Escape hatch: set ALLOW_NETWORK=1 for deliberate live measurement runs.
"""

from __future__ import annotations

import os
import socket
from unittest.mock import patch

import pytest

# Loopback addresses that are always allowed (local services like Langfuse)
_LOOPBACK_PREFIXES = ("127.", "::1", "localhost")


class NetworkBlockedError(OSError):
    """Raised when a test attempts a non-loopback network connection."""

    def __init__(self, address: tuple) -> None:
        super().__init__(
            f"Network connection blocked by test guard: {address}. "
            f"Set ALLOW_NETWORK=1 to permit external connections."
        )


def _is_loopback(address: tuple) -> bool:
    """Check if the target address is loopback."""
    if not address:
        return False
    host = str(address[0])
    return any(host.startswith(prefix) or host == prefix for prefix in _LOOPBACK_PREFIXES)


def _guarded_connect(self: socket.socket, address: tuple) -> None:
    """Replacement for socket.socket.connect that blocks non-loopback."""
    if _is_loopback(address):
        return _original_connect(self, address)
    raise NetworkBlockedError(address)


# Store original so the guard can call through for loopback
_original_connect = socket.socket.connect


@pytest.fixture(autouse=True)
def _network_guard(monkeypatch: pytest.MonkeyPatch) -> None:
    """Auto-applied fixture that blocks non-loopback connections.

    Disabled when ALLOW_NETWORK=1 is set in the environment.
    Also sets AWS_EC2_METADATA_DISABLED=true to prevent botocore's
    implicit metadata-service walk.
    """
    if os.environ.get("ALLOW_NETWORK", "").strip() == "1":
        return  # Escape hatch: allow all connections

    # Block EC2 metadata service (belt-and-suspenders with the socket guard)
    monkeypatch.setenv("AWS_EC2_METADATA_DISABLED", "true")

    # Patch socket.connect at the class level
    monkeypatch.setattr(socket.socket, "connect", _guarded_connect)
