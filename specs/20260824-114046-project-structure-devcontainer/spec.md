# Feature Specification: Project Structure & Devcontainer

**Feature Branch**: `20260824-114046-project-structure-devcontainer`

**Created**: 2026-08-24

**Status**: Draft

**Input**: User description: "Build devcontainer from the ref-devcontainer reference project and project structure. Use time-based IDs for speckit. Scaffold the AI testing framework per constitution v2.0.0 — Langfuse sidecar, multi-language (Python/TS/Java), parameterized notebooks, OTel pre-wiring, network isolation, golden datasets."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Zero-Config Devcontainer Boot (Priority: P1)

A developer clones the repository and opens it in a devcontainer-compatible editor
(VS Code, JetBrains with devcontainer support, or GitHub Codespaces). The
devcontainer builds and starts all services automatically. Within 5 minutes of
opening, the developer has Langfuse UI accessible, Python and TypeScript environments
working, and can run a template notebook that emits a trace visible in Langfuse.

**Why this priority**: Without the devcontainer, nothing else in the framework works.
Every other spec depends on this scaffold existing and booting cleanly.

**Independent Test**: Open the devcontainer from a fresh clone. Verify Langfuse UI
loads at localhost:3000, `python --version` and `node --version` resolve, and
`uv sync` + `npm ci` succeed without errors.

**Acceptance Scenarios**:

1. **Given** a fresh clone of the repository, **When** the developer opens the
   devcontainer, **Then** all sidecar services (Langfuse, Postgres, ClickHouse,
   Redis, MinIO) start automatically and Langfuse UI is accessible at the
   forwarded port.
2. **Given** the devcontainer is running, **When** the developer runs
   `uv sync && npm ci`, **Then** all Python and TypeScript dependencies install
   without errors and all version pins are exact (no ranges).
3. **Given** the devcontainer has been rebuilt (`docker compose build`), **When**
   the developer starts it again, **Then** all prior Langfuse trace data is
   preserved (bind-mount durability).

---

### User Story 2 - First Notebook Trace (Priority: P1)

A developer opens the Python template notebook, runs all cells without editing any
code, and sees a trace appear in the local Langfuse instance under the default
project.

**Why this priority**: This proves the OTel → Langfuse wiring works end-to-end and
validates the parameterized notebook pattern. It's the "hello world" that confirms
the framework is functional.

**Independent Test**: Run the template notebook via Papermill with default parameters.
Verify a trace exists in Langfuse with the expected project name, model name, and
token count attributes.

**Acceptance Scenarios**:

1. **Given** the devcontainer is running and dependencies are installed, **When**
   the developer runs the Python template notebook, **Then** a trace appears in
   Langfuse within 30 seconds showing the model call, token usage, and latency.
2. **Given** the template notebook, **When** the developer changes only the
   `langfuse_project` parameter, **Then** the trace appears under the new project
   name in Langfuse (no code changes needed).
3. **Given** the template notebook, **When** executed via Papermill with
   `-p model_id "different-model"`, **Then** the notebook runs headlessly and the
   trace shows the specified model.

---

### User Story 3 - Network Isolation Enforcement (Priority: P2)

A developer runs the automated test suite. Any test that attempts an outbound
network connection (to AWS, to any external service) is blocked by the socket-level
guard. The guard itself is proven to fire by its own test.

**Why this priority**: Constitution Principle IV is NON-NEGOTIABLE. Without this,
tests silently hit live endpoints, cost money, and become non-deterministic.

**Independent Test**: Run `pytest` without `ALLOW_NETWORK=1`. Verify that a test
attempting `requests.get("https://example.com")` raises an OSError. Verify that
with `ALLOW_NETWORK=1`, the same call succeeds.

**Acceptance Scenarios**:

1. **Given** the test suite is running without `ALLOW_NETWORK=1`, **When** any code
   attempts a non-loopback network connection, **Then** the socket guard raises an
   OSError and the connection is blocked.
2. **Given** the socket guard is active, **When** a test connects to `localhost`
   services (Langfuse, Postgres), **Then** the connection succeeds (loopback is
   allowed).
3. **Given** `ALLOW_NETWORK=1` is set, **When** a test attempts an external
   connection, **Then** it succeeds (env escape works).

---

### User Story 4 - Project Directory Navigation (Priority: P2)

A developer new to the project can find any artifact by its category: source code
is in `src/`, notebooks in `notebooks/`, test datasets in `datasets/`, evaluation
scripts in `evals/`, and specs in `specs/`. The structure is self-documenting.

**Why this priority**: A confusing layout slows everyone down. The structure must
be obvious to a developer who has never seen the project before.

**Independent Test**: Ask a developer unfamiliar with the project: "Where would you
put a new golden dataset for a taxonomy-mapping test?" Answer should be obvious from
the directory names alone.

**Acceptance Scenarios**:

1. **Given** the project scaffold, **When** a developer looks at the top-level
   directories, **Then** each directory's purpose is clear from its name and a
   one-line comment in the README.
2. **Given** the scaffold, **When** a developer needs to add a new Python evaluator,
   **Then** they know to place it in `src/python/ai_testing/evaluators/`.
3. **Given** the scaffold, **When** a developer wants to create a new test project's
   golden dataset, **Then** they create `datasets/golden/<project-name>/cases.yaml`.

---

### User Story 5 - TypeScript Notebook Parity (Priority: P3)

A developer opens the TypeScript template notebook (`.nnb`), runs all cells, and
sees a trace in Langfuse — the same experience as the Python notebook.

**Why this priority**: The constitution requires multi-format notebooks. TypeScript
parity ensures the framework isn't Python-only in practice.

**Independent Test**: Run the TypeScript template notebook. Verify a trace appears
in Langfuse with OTel attributes.

**Acceptance Scenarios**:

1. **Given** the devcontainer is running and Node dependencies are installed, **When**
   the developer runs the TypeScript template notebook, **Then** a trace appears in
   Langfuse showing the LangChain.js model call.
2. **Given** the TS notebook, **When** the developer changes the top-level config
   block's `langfuseProject` value, **Then** traces route to the new project.

---

### User Story 6 - Kotlin Notebook Support (Priority: P3)

A developer creates or opens a Kotlin notebook (`.ipynb` with Kotlin kernel), runs
cells with Kotlin code, and the Kotlin Jupyter kernel executes them using the
project's installed JDK. The kernel is pre-installed in the devcontainer — no manual
kernel installation needed.

**Why this priority**: Java/Kotlin is the third language in the stack (LangChain4j,
LangGraph4j). Interactive notebook exploration must work for all three languages
without manual setup.

**Independent Test**: Open the Kotlin template notebook. Run a cell that prints
`"Hello from Kotlin"`. Verify the kernel resolves and executes without error.

**Acceptance Scenarios**:

1. **Given** the devcontainer is running, **When** the developer opens a `.ipynb`
   file and selects the Kotlin kernel from the kernel picker, **Then** the Kotlin
   kernel is available and starts without errors.
2. **Given** a Kotlin notebook, **When** the developer uses `@file:DependsOn` to
   pull a LangChain4j dependency, **Then** the dependency resolves and the code
   executes successfully.
3. **Given** the devcontainer has been rebuilt, **When** the developer opens a
   Kotlin notebook, **Then** the kernel is still available (installed at image
   build time, not at runtime).

---

### Edge Cases

- What happens when Langfuse sidecar fails to start? → Notebooks still run but
  tracing silently degrades (no crash); a warning is emitted.
- What happens when `docker compose down -v` is run accidentally? → Langfuse data
  is lost (bind-mount doesn't protect against explicit `-v`). README documents this
  as the ONLY data-loss path.
- What happens when the developer has no AWS credentials? → All offline tests pass
  (network-isolated). Only live measurement runs fail, and they fail with a clear
  "no credentials" message, not a metadata-service timeout.
- What happens when a notebook is run without the devcontainer (e.g. bare metal)? →
  OTel tracing setup detects missing `LANGFUSE_HOST` and logs a warning rather than
  crashing. Notebook executes without tracing.
- What happens when the Kotlin kernel fails to start? → The postcreate verification
  script detects the failure and runs `python -m kotlin_kernel fix-kernelspec-location`
  as remediation. If Java is not on PATH, a clear error message is emitted.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: System MUST provide a devcontainer configuration that boots all
  required services (Langfuse, Postgres, ClickHouse, Redis, MinIO) on
  `docker compose up` with zero manual intervention.
- **FR-002**: All Langfuse persistent state MUST be bind-mounted to
  `.langfuse/data/` on the host filesystem, not stored in Docker named volumes.
- **FR-003**: Default Langfuse credentials MUST be hardcoded in the compose
  configuration and exposed as environment variables to the workspace container.
- **FR-004**: The devcontainer MUST follow the ref-devcontainer pattern: Dockerfile
  with `.env`-pinned versions, docker-compose.yml with hardened sidecars,
  lifecycle scripts in `postcreate.d/` and `poststart.d/`.
- **FR-005**: The project MUST include `pyproject.toml` (uv-managed, exact-pinned),
  `package.json` + `package-lock.json` (exact-pinned), and `mise.toml` + `mise.lock`
  for polyglot version management.
- **FR-006**: A shared Python tracing module MUST configure OTel → Langfuse using
  environment variables injected by the devcontainer. One import, tracing works.
- **FR-007**: A shared TypeScript tracing module MUST provide the same OTel →
  Langfuse wiring for LangChain.js notebooks.
- **FR-008**: A Python `conftest.py` MUST implement a socket-level network guard
  that blocks non-loopback connections by default, with `ALLOW_NETWORK=1` as the
  env escape and `AWS_EC2_METADATA_DISABLED=true` set in the test path.
- **FR-009**: Template notebooks (one Python, one TypeScript) MUST demonstrate the
  parameterized pattern: parameters cell first, tracing setup second, logic cells
  that read only from parameters.
- **FR-010**: The `datasets/golden/` directory structure MUST be scaffolded with an
  initial `resume-parser` project containing at least one synthetic test case.
- **FR-011**: `LangSmith` tracing MUST be explicitly disabled
  (`LANGCHAIN_TRACING_V2=false`) in the devcontainer environment.
- **FR-012**: All dependency versions MUST be exact-pinned (no `^`, `~`, `>=`,
  or `*` ranges). Python via `uv.lock`, Node via `package-lock.json`.
- **FR-013**: The devcontainer MUST include VS Code extensions for notebook support:
  `ms-toolsai.jupyter` (Jupyter notebooks) and `donjayamanne.typescript-notebook`
  (TypeScript `.nnb` notebooks). These are declared in `devcontainer.json`
  customizations so they install automatically on container creation.
- **FR-014**: The Kotlin Jupyter kernel (`kotlin-jupyter-kernel`) MUST be installed
  in the devcontainer image at build time (not at runtime). The kernel spec MUST be
  registered so it appears in the VS Code Jupyter kernel picker without manual
  intervention. Java MUST be on PATH for the kernel to function.
- **FR-015**: A `postcreate.d/` script MUST verify that all three notebook kernels
  (Python, Kotlin) are registered and resolvable. If the Kotlin kernel fails to
  start, the script MUST run `python -m kotlin_kernel fix-kernelspec-location`
  as a remediation step.

### Key Entities

- **Devcontainer**: The development environment definition (Dockerfile, compose,
  lifecycle scripts) that produces a reproducible, fully-wired workspace.
- **Langfuse Sidecar**: The local observability stack (Langfuse + backing services)
  running alongside the workspace container.
- **Golden Dataset**: A versioned collection of test inputs + expected outputs for
  a specific test project, stored in `datasets/golden/<project>/`.
- **Template Notebook**: A ready-to-run notebook demonstrating the parameterized
  pattern with OTel tracing — the "hello world" of the framework. One per language
  (Python, TypeScript, Kotlin).
- **Kotlin Jupyter Kernel**: The `kotlin-jupyter-kernel` package that enables
  running Kotlin code in `.ipynb` notebooks via the standard Jupyter protocol.
  Supports REPL commands, `@file:DependsOn` dependency resolution, autocompletion,
  and rich output rendering.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A developer with Docker installed can go from `git clone` to seeing a
  trace in Langfuse UI in under 5 minutes (measured wall-clock time).
- **SC-002**: `uv sync` and `npm ci` both complete with zero errors and zero
  warnings about unpinned dependencies.
- **SC-003**: The socket guard blocks 100% of non-loopback network attempts when
  `ALLOW_NETWORK` is unset, verified by its own test.
- **SC-004**: The template Python notebook produces a Langfuse trace containing:
  model name, input/output token counts, and latency — all visible in the UI.
- **SC-005**: Rebuilding the devcontainer image (`docker compose build && up`)
  preserves all prior Langfuse trace data (zero data loss on rebuild).
- **SC-006**: Every dependency across Python, TypeScript, and mise.toml uses an
  exact version pin (zero floating ranges in committed lockfiles).

## Assumptions

- Developer has Docker Desktop (or compatible container runtime) installed on their
  machine. No other prerequisites beyond `git clone`.
- The ref-devcontainer pattern (lifecycle scripts, `.env` pins, hardened sidecars)
  is the organizational standard and does not require justification.
- Port offset +100 is available for this project (not yet claimed in any registry).
  Postgres on 5532, Langfuse on 3100, ClickHouse on 9100, etc.
- Java/Gradle scaffold is included in the directory layout but its dependencies are
  not fully wired in this spec (deferred to a Java-specific spec when needed).
- Kotlin notebooks use the standard `.ipynb` format with the Kotlin kernel (not a
  separate file extension). The `notebooks/` directory organizes by language:
  `python/`, `typescript/`, `kotlin/`.
- Gradle is the Java build tool (matching ref-devcontainer precedent).
- `docker-compose.override.yml` is supported for developer-local customization
  (e.g. mounting host `~/.aws` read-only) but not committed to version control.
