"""Langfuse tracing setup for LangChain notebooks.

Import `setup_tracing()` in the second cell of any notebook (after parameters).
One call wires LangChain to the local Langfuse instance using environment
variables injected by the devcontainer. Gracefully degrades if Langfuse is
unavailable.

Loads runtime config (AWS_PROFILE, AWS_REGION, LANGFUSE_PROJECT) from the
project root `.env` file so you can change profiles without rebuilding.

Usage:
    from ai_testing.tracing import setup_tracing
    handler = setup_tracing(project_name="my-project")

    # Pass handler to LangChain calls:
    llm.invoke("hello", config={"callbacks": [handler]})
"""

from __future__ import annotations

import logging
import os
from pathlib import Path

logger = logging.getLogger(__name__)


def _load_root_dotenv() -> None:
    """Load the project root .env file if it exists (runtime config)."""
    # Walk up from this file to find the project root .env
    current = Path(__file__).resolve()
    for parent in current.parents:
        env_file = parent / ".env"
        if env_file.exists() and (parent / "pyproject.toml").exists():
            with open(env_file) as f:
                for line in f:
                    line = line.strip()
                    if not line or line.startswith("#") or "=" not in line:
                        continue
                    key, _, value = line.partition("=")
                    key = key.strip()
                    value = value.strip()
                    # Don't override existing env vars (container-injected take priority)
                    os.environ.setdefault(key, value)
            return


def setup_tracing(
    project_name: str | None = None,
    *,
    host: str | None = None,
    public_key: str | None = None,
    secret_key: str | None = None,
):
    """Configure Langfuse tracing for LangChain calls.

    Args:
        project_name: Langfuse project to write traces to. Falls back to
            LANGFUSE_PROJECT env var, then "ai-testing-default".
        host: Langfuse base URL. Falls back to LANGFUSE_HOST env var.
        public_key: Falls back to LANGFUSE_PUBLIC_KEY env var.
        secret_key: Falls back to LANGFUSE_SECRET_KEY env var.

    Returns:
        The Langfuse CallbackHandler for LangChain (pass to `config={"callbacks": [handler]}`),
        or None if tracing could not be configured.
    """
    # Load runtime config from project root .env (AWS_PROFILE, LANGFUSE_PROJECT, etc.)
    _load_root_dotenv()

    resolved_host = host or os.environ.get("LANGFUSE_HOST", "")
    resolved_pk = public_key or os.environ.get("LANGFUSE_PUBLIC_KEY", "")
    resolved_sk = secret_key or os.environ.get("LANGFUSE_SECRET_KEY", "")
    resolved_project = (
        project_name
        or os.environ.get("LANGFUSE_PROJECT")
        or "ai-testing-default"
    )

    if not resolved_host:
        logger.warning(
            "LANGFUSE_HOST not set — tracing disabled. "
            "Run inside the devcontainer for automatic tracing."
        )
        return None

    try:
        from langfuse.langchain import CallbackHandler

        # Langfuse SDK v4 uses OTel internally — ensure env vars are set correctly
        # Do NOT set OTEL_SDK_DISABLED (that kills Langfuse v4 tracing)
        os.environ.pop("OTEL_SDK_DISABLED", None)

        # Set Langfuse connection env vars (SDK reads these)
        os.environ["LANGFUSE_HOST"] = resolved_host
        os.environ["LANGFUSE_PUBLIC_KEY"] = resolved_pk
        os.environ["LANGFUSE_SECRET_KEY"] = resolved_sk

        handler = CallbackHandler()

        logger.info(
            "Tracing configured → %s (project: %s)",
            resolved_host,
            resolved_project,
        )
        return handler

    except ImportError:
        logger.warning("langfuse package not installed — tracing disabled.")
        return None
    except Exception as exc:
        logger.warning("Failed to configure tracing: %s — continuing without it.", exc)
        return None
