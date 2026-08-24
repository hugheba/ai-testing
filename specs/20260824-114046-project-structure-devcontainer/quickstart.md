# Quickstart Validation: Project Structure & Devcontainer

This guide validates that the scaffold is working end-to-end. Run these scenarios
after implementation to prove all acceptance criteria are met.

## Prerequisites

- Docker Desktop (or compatible container runtime) installed
- VS Code with Dev Containers extension, OR JetBrains with devcontainer support
- Git

## Scenario 1: Zero-Config Boot (validates US-1, FR-001–FR-004)

```bash
# Clone the repo
git clone <repo-url> ai-testing && cd ai-testing

# Open in VS Code with devcontainer
code .
# → Click "Reopen in Container" when prompted

# OR from CLI:
devcontainer up --workspace-folder .
```

**Expected outcome**:
- Container builds and starts (< 5 minutes)
- Langfuse UI accessible at `http://localhost:3100`
- `python --version` returns Python 3.14.x
- `node --version` returns v24.x
- `java --version` returns GraalVM CE 25.x
- `kotlin -version` returns 2.4.x

## Scenario 2: Dependency Installation (validates US-1, FR-005, FR-012)

```bash
# Inside the devcontainer
uv sync
npm ci
```

**Expected outcome**:
- Both complete with zero errors
- `uv.lock` has no diff (already committed, pins match)
- `package-lock.json` has no diff
- No `^` or `~` ranges in `pyproject.toml` or `package.json`

## Scenario 3: First Python Trace (validates US-2, FR-006, FR-009, SC-004)

```bash
# Run the template notebook headlessly
papermill notebooks/python/template-hello-trace.ipynb /tmp/output.ipynb
```

**Expected outcome**:
- Notebook executes without errors
- Open `http://localhost:3100` → Traces tab
- A trace appears under project `ai-testing-default` showing:
  - Model name
  - Input/output token counts
  - Latency duration

## Scenario 4: Parameterized Project Isolation (validates US-2, FR-003)

```bash
# Run with a different project name
papermill notebooks/python/template-hello-trace.ipynb /tmp/output2.ipynb \
  -p langfuse_project "my-experiment"
```

**Expected outcome**:
- Langfuse UI shows a new project `my-experiment`
- The trace appears under `my-experiment`, not `ai-testing-default`

## Scenario 5: Network Isolation (validates US-3, FR-008, SC-003)

```bash
# Run tests without network escape
pytest tests/

# Expected: all tests pass, including test_network_guard.py which proves the guard fires
```

**Expected outcome**:
- `test_network_guard.py` passes — it attempts an external connection and asserts
  that OSError is raised
- No test makes a live network call

```bash
# Verify escape works
ALLOW_NETWORK=1 pytest tests/unit/test_network_guard.py::test_escape_allows_connection
```

**Expected outcome**:
- The escape test passes — external connection succeeds when env var is set

## Scenario 6: TypeScript Notebook (validates US-5, FR-007, FR-013)

Open `notebooks/typescript/template-hello-trace.nnb` in VS Code.

**Expected outcome**:
- TypeScript notebook extension recognizes the file
- Cells execute without errors
- A trace appears in Langfuse under the configured project

## Scenario 7: Kotlin Notebook (validates US-6, FR-014)

Open `notebooks/kotlin/template-hello-trace.ipynb` in VS Code.

**Expected outcome**:
- Kernel picker shows "Kotlin" as an available kernel
- Select Kotlin kernel → cells execute Kotlin code
- `println("Hello from Kotlin")` outputs correctly
- A cell using `@file:DependsOn` resolves the dependency

## Scenario 8: Data Durability (validates US-1 acceptance #3, SC-005)

```bash
# Stop and rebuild the container
docker compose -f .devcontainer/docker-compose.yml down
docker compose -f .devcontainer/docker-compose.yml build
docker compose -f .devcontainer/docker-compose.yml up -d
```

**Expected outcome**:
- Langfuse UI at `http://localhost:3100` shows all traces from prior scenarios
- Zero data loss

## Scenario 9: Directory Structure (validates US-4)

```bash
# From repo root, verify structure exists
ls src/python/ai_testing/
ls src/typescript/src/
ls src/java/src/main/kotlin/
ls notebooks/python/ notebooks/typescript/ notebooks/kotlin/
ls datasets/golden/resume-parser/
ls evals/
ls tests/
```

**Expected outcome**:
- All directories exist with their expected contents
- Structure matches the plan's "Source Code" tree

## Validation Summary

| Scenario | Success Criteria Met |
|----------|---------------------|
| 1. Boot | SC-001 (< 5 min) |
| 2. Deps | SC-002 (zero errors), SC-006 (exact pins) |
| 3. Trace | SC-004 (trace visible) |
| 4. Isolation | Principle VIII per-project |
| 5. Guard | SC-003 (100% blocked) |
| 6. TS | FR-007, FR-013 |
| 7. Kotlin | FR-014, FR-015 |
| 8. Durability | SC-005 (zero data loss) |
| 9. Structure | FR layout requirements |
