# Research: Project Structure & Devcontainer

## R1. Langfuse v3 Self-Hosting (Docker Compose)

**Decision**: Langfuse v3 with Postgres, ClickHouse, Redis, MinIO as docker-compose sidecars.

**Rationale**: Langfuse v3 requires these four backing services. The official
`docker-compose.yml` from langfuse/langfuse provides the reference. We adapt it
to the ref-devcontainer hardening pattern (digest-pinned images, no-new-privileges,
cap_drop ALL, health checks) and bind-mount all data directories.

**Alternatives considered**:
- Langfuse v2 (simpler, only Postgres) — rejected: v2 is legacy, v3 has OTel OTLP
  endpoint which we need for cross-language tracing.
- Phoenix (no Docker needed) — rejected: user chose Langfuse for richer UI, dataset
  management, and per-project isolation.

**Key findings**:
- Langfuse v3 Docker image: `langfuse/langfuse:3` (digest-pin in .env)
- Required env vars: `DATABASE_URL`, `CLICKHOUSE_URL`, `REDIS_URL`, `S3_*` (MinIO)
- Default API keys: set via `LANGFUSE_INIT_*` env vars for auto-provisioning on boot
- OTLP endpoint: `http://langfuse:3000/api/public/otel` (internal compose network)
- From workspace container: `http://langfuse:3000` (service name resolution)

## R2. Kotlin Jupyter Kernel Installation

**Decision**: Install `kotlin-jupyter-kernel` via pip at Dockerfile build time,
register kernel spec with `python -m kotlin_kernel add-kernel`.

**Rationale**: Installing at build time (not postcreate) ensures the kernel survives
container rebuilds without re-downloading. The kernel requires Java on PATH, which
mise provides via GraalVM.

**Alternatives considered**:
- Install at postcreate.d — rejected: slower container starts, kernel lost on prune.
- Use conda — rejected: project uses uv/pip, not conda.

**Key findings**:
- Package: `kotlin-jupyter-kernel` (pip install)
- Registration: `python -m kotlin_kernel add-kernel`
- Troubleshooting: `python -m kotlin_kernel fix-kernelspec-location`
- Requires: Java 11+ on PATH (GraalVM 25 satisfies this)
- Features: `@file:DependsOn("group:artifact:version")` for inline dependency
  resolution, autocompletion, rich output

## R3. Port Offset Allocation

**Decision**: Claim port offset +100 for this project.

**Rationale**: +1000 is reserved for the ref-devcontainer template itself. +100 is
the first available offset for a real project. This gives:

| Service     | Container Port | Host Port (offset +100) |
|-------------|---------------|------------------------|
| Langfuse    | 3000          | 3100                   |
| Postgres    | 5432          | 5532                   |
| ClickHouse  | 8123          | 8223                   |
| Redis       | 6379          | 6479                   |
| MinIO       | 9000          | 9100                   |
| MinIO Console | 9001        | 9101                   |

**Alternatives considered**:
- +200, +300 — equally valid; +100 chosen as first-available convention.

## R4. OTel Tracing Wiring Pattern

**Decision**: A single `tracing.py` module (Python) and `tracing.ts` (TypeScript)
that reads env vars and configures OTel + Langfuse in one import.

**Rationale**: Notebooks should not repeat OTel setup boilerplate. One import in
the second cell (after parameters) enables tracing for the entire notebook.

**Key findings**:
- Python: `langfuse` SDK wraps OTel internally. Use `from langfuse import Langfuse`
  + `langfuse.configure(host=os.environ["LANGFUSE_HOST"], ...)`. For LangChain,
  the `CallbackHandler` is deprecated in favor of OTel span processor.
- TypeScript: `langfuse` npm package + `@opentelemetry/sdk-node` + OTLP exporter.
- Environment variables (injected by devcontainer):
  - `LANGFUSE_HOST=http://langfuse:3000`
  - `LANGFUSE_PUBLIC_KEY=pk-lf-dev-default`
  - `LANGFUSE_SECRET_KEY=sk-lf-dev-default`
  - `OTEL_EXPORTER_OTLP_ENDPOINT=http://langfuse:3000/api/public/otel`
  - `LANGCHAIN_TRACING_V2=false`
  - `AWS_EC2_METADATA_DISABLED=true`
- Graceful degradation: if `LANGFUSE_HOST` is unset (running outside devcontainer),
  log a warning and skip tracing configuration — don't crash.

## R5. Network Isolation Guard

**Decision**: Implement a socket-level guard that blocks non-loopback connects.

**Rationale**: A proven pattern for test isolation. It blocks
non-loopback connects at the socket level, raises OSError (so client libs treat it
as a transport failure), and has an env escape (`ALLOW_NETWORK=1`).

**Key findings**:
- Implementation: monkeypatch `socket.socket.connect` in a pytest fixture.
- Allowed: `127.0.0.1`, `::1`, `localhost` (loopback for Langfuse/Postgres access).
- Blocked: everything else (including `169.254.169.254` — EC2 metadata).
- The guard MUST have its own test proving it fires (test_network_guard.py).
- `AWS_EC2_METADATA_DISABLED=true` is belt-and-suspenders alongside the guard.

## R6. VS Code Extensions for Notebooks

**Decision**: Include `ms-toolsai.jupyter` and `donjayamanne.typescript-notebook`
in `devcontainer.json` customizations.

**Rationale**: These are the standard VS Code extensions for Jupyter and TypeScript
notebook support. Without them declared in devcontainer.json, developers must
manually install them.

**Key findings**:
- `ms-toolsai.jupyter` — official Microsoft Jupyter extension; provides kernel
  picker, cell execution, variable explorer, Papermill integration.
- `donjayamanne.typescript-notebook` — TypeScript notebook (`.nnb` format) support.
- Both auto-install when declared in `devcontainer.json` customizations.
- The Kotlin kernel appears in the Jupyter kernel picker once `kotlin-jupyter-kernel`
  is installed and registered — no additional extension needed.

## R7. Langfuse Auto-Provisioning

**Decision**: Use `LANGFUSE_INIT_*` environment variables to auto-create a default
organization, project, and API keys on first boot.

**Rationale**: Constitution Principle VIII requires zero-config developer experience.
The developer should never need to sign up, create a project, or generate keys.

**Key findings**:
- Langfuse v3 supports init env vars:
  - `LANGFUSE_INIT_ORG_ID`, `LANGFUSE_INIT_ORG_NAME`
  - `LANGFUSE_INIT_PROJECT_ID`, `LANGFUSE_INIT_PROJECT_NAME`
  - `LANGFUSE_INIT_PROJECT_PUBLIC_KEY`, `LANGFUSE_INIT_PROJECT_SECRET_KEY`
  - `LANGFUSE_INIT_USER_EMAIL`, `LANGFUSE_INIT_USER_PASSWORD`, `LANGFUSE_INIT_USER_NAME`
- These create the resources on first boot if they don't exist. Subsequent boots
  are idempotent.
- Default project: `ai-testing-default`. Additional projects created by notebooks
  via the Langfuse API when they pass a new `langfuse_project` parameter.
