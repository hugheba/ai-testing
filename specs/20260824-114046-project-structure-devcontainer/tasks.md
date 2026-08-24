# Tasks: Project Structure & Devcontainer

**Input**: Design documents from `specs/20260824-114046-project-structure-devcontainer/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, quickstart.md

**Tests**: Network guard has its own tests (FR-008 requirement). No other tests explicitly requested in the spec.

**Organization**: Tasks grouped by user story for independent implementation and testing.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (US1–US6)
- Exact file paths included in descriptions

## Phase 1: Setup (Project Initialization)

**Purpose**: Create the base project structure and configuration files

- [x] T001 Create top-level directory structure per plan.md (`src/python/ai_testing/`, `src/typescript/src/`, `src/java/src/main/kotlin/`, `notebooks/python/`, `notebooks/typescript/`, `notebooks/kotlin/`, `datasets/golden/resume-parser/sources/`, `datasets/adversarial/`, `evals/`, `tests/unit/`)
- [x] T002 [P] Create `mise.toml` with Python 3.14, Node 24, Java GraalVM CE 25, Kotlin 2.4, Gradle, uv — referencing `.devcontainer/.env` for versions
- [x] T003 [P] Create `pyproject.toml` with exact-pinned dependencies (pydantic-ai, pydantic-evals, langchain, langchain-aws, langgraph, opentelemetry-sdk, opentelemetry-exporter-otlp, langfuse, genai-prices, papermill, kotlin-jupyter-kernel, pytest)
- [x] T004 [P] Create root `package.json` with exact-pinned dependencies (langchain, @langchain/aws, @langchain/langgraph, @opentelemetry/sdk-node, @opentelemetry/exporter-trace-otlp-http, langfuse)
- [x] T005 [P] Create `src/java/build.gradle.kts` and `src/java/settings.gradle.kts` with langchain4j, langgraph4j, opentelemetry-sdk dependencies
- [x] T006 [P] Create `.gitignore` covering `.langfuse/data/`, `.venv/`, `node_modules/`, `build/`, `__pycache__/`, `*.pyc`, `.gradle/`
- [x] T007 [P] Create `.editorconfig` with standard formatting rules
- [x] T008 [P] Create `README.md` with project overview, directory purpose guide, and quickstart reference

---

## Phase 2: Foundational (Devcontainer Infrastructure)

**Purpose**: Build the devcontainer that everything else depends on. MUST complete before any user story work.

**⚠️ CRITICAL**: No notebook or tracing work can begin until the devcontainer boots cleanly.

- [x] T009 Create `.devcontainer/.env` with all version pins: base image digest, apt packages, mise version, Langfuse image + digest, Postgres image + digest, ClickHouse image + digest, Redis image + digest, MinIO image + digest, kotlin-jupyter-kernel version
- [x] T010 Create `.devcontainer/Dockerfile` following ref-devcontainer pattern: base image from digest, apt packages pinned, mise install, kotlin-jupyter-kernel install + `python -m kotlin_kernel add-kernel`, JAVA_HOME symlink, workspace ownership
- [x] T011 Create `.devcontainer/docker-compose.yml` with services: `app` (workspace), `langfuse` (Langfuse v3), `postgres` (bind-mount to `.langfuse/data/postgres/`), `clickhouse` (bind-mount to `.langfuse/data/clickhouse/`), `redis` (bind-mount to `.langfuse/data/redis/`), `minio` (bind-mount to `.langfuse/data/minio/`). Port offset +100. Hardened sidecars (no-new-privileges, cap_drop ALL). Environment variables for Langfuse auto-provisioning and tracing wiring.
- [x] T012 Create `.devcontainer/devcontainer.json` with: dockerComposeFile reference, service `app`, workspaceFolder, forwardPorts (3100 for Langfuse UI), VS Code extensions (`ms-toolsai.jupyter`, `donjayamanne.typescript-notebook`, `ms-python.python`, `ms-python.vscode-pylance`), postCreateCommand, postStartCommand
- [x] T013 Create `.devcontainer/scripts/devcontainer-phase.sh` (port from ref-devcontainer: lifecycle runner with logging, continue-and-report, health checks)
- [x] T014 [P] Create `.devcontainer/scripts/postcreate.d/000-mise-trust.sh` — run `mise trust` and `mise install`
- [x] T015 [P] Create `.devcontainer/scripts/postcreate.d/001-install-deps.sh` — run `uv sync` and `npm ci`
- [x] T016 [P] Create `.devcontainer/scripts/postcreate.d/002-verify-kernels.sh` — verify Python and Kotlin Jupyter kernels are registered; run `python -m kotlin_kernel fix-kernelspec-location` if Kotlin kernel missing
- [x] T017 Create `.devcontainer/scripts/poststart.d/001-verify-langfuse.sh` — health-check Langfuse sidecar (wait for HTTP 200 on /api/public/health), warn if unavailable
- [x] T018 Create `.langfuse/data/.gitkeep` and ensure `.langfuse/data/` subdirectories exist (postgres, clickhouse, minio, redis)
- [ ] T019 Generate `uv.lock` by running `uv lock` (committed lockfile)
- [ ] T020 Generate `package-lock.json` by running `npm install` (committed lockfile)
- [ ] T021 Generate `mise.lock` by running `mise install` inside the container

**Checkpoint**: Devcontainer boots cleanly. `docker compose up` starts all services. Langfuse UI accessible at localhost:3100. Python, Node, Java, Kotlin all resolve via mise shims.

---

## Phase 3: User Story 1 - Zero-Config Devcontainer Boot (Priority: P1) 🎯 MVP

**Goal**: Developer clones repo, opens devcontainer, everything works in < 5 minutes.

**Independent Test**: Open devcontainer from fresh clone. Verify all services start, Langfuse UI loads, language runtimes resolve.

- [x] T022 [US1] Validate docker-compose.yml: `docker compose config` passes with no warnings in `.devcontainer/docker-compose.yml`
- [x] T023 [US1] Validate Langfuse auto-provisioning: on first boot, default org/project/API keys are created via `LANGFUSE_INIT_*` env vars in `.devcontainer/docker-compose.yml`
- [x] T024 [US1] Validate bind-mount durability: run `docker compose down && docker compose up -d`, verify Langfuse data persists in `.langfuse/data/`
- [x] T025 [US1] Validate `LangSmith` disabled: confirm `LANGCHAIN_TRACING_V2=false` in compose environment and no LangSmith traffic on boot

**Checkpoint**: User Story 1 complete — fresh clone → devcontainer → all services green.

---

## Phase 4: User Story 2 - First Notebook Trace (Priority: P1)

**Goal**: Template Python notebook runs and produces a trace in Langfuse.

**Independent Test**: `papermill notebooks/python/template-hello-trace.ipynb /tmp/out.ipynb` → trace visible in Langfuse UI.

- [x] T026 [P] [US2] Create Python tracing module in `src/python/ai_testing/tracing.py` — configure OTel + Langfuse from env vars, graceful degradation if LANGFUSE_HOST missing
- [x] T027 [P] [US2] Create Python package init files: `src/python/ai_testing/__init__.py`, `src/python/ai_testing/schemas/__init__.py`, `src/python/ai_testing/evaluators/__init__.py`, `src/python/ai_testing/parsers/__init__.py`, `src/python/ai_testing/costing/__init__.py`
- [x] T028 [US2] Create Python template notebook in `notebooks/python/template-hello-trace.ipynb` — parameters cell (model_id, dataset_path, langfuse_project, output_dir), tracing setup cell (import from ai_testing.tracing), demo LangChain call cell, result display cell
- [x] T029 [US2] Validate end-to-end: run template notebook via Papermill, verify trace appears in Langfuse with model name, token counts, latency

**Checkpoint**: User Story 2 complete — Python notebook → Langfuse trace in < 30s.

---

## Phase 5: User Story 3 - Network Isolation Enforcement (Priority: P2)

**Goal**: Socket-level guard blocks all non-loopback network in the test suite.

**Independent Test**: `pytest tests/` passes; test_network_guard.py proves the guard fires.

- [x] T030 [US3] Create socket guard in `tests/conftest.py` — monkeypatch `socket.socket.connect`, allow loopback only, raise OSError for non-loopback, respect `ALLOW_NETWORK=1` env escape, set `AWS_EC2_METADATA_DISABLED=true`
- [x] T031 [US3] Create guard self-test in `tests/unit/test_network_guard.py` — test that external connect raises OSError, test that loopback succeeds, test that `ALLOW_NETWORK=1` escape works
- [x] T032 [US3] Validate: run `pytest tests/unit/test_network_guard.py` — all tests pass

**Checkpoint**: User Story 3 complete — network isolation proven by its own test.

---

## Phase 6: User Story 4 - Project Directory Navigation (Priority: P2)

**Goal**: Directory layout is self-documenting; every artifact category has an obvious home.

**Independent Test**: All expected directories exist with placeholder content.

- [x] T033 [P] [US4] Create `datasets/golden/resume-parser/cases.yaml` with one synthetic test case (minimal pydantic-evals Dataset format)
- [x] T034 [P] [US4] Create `datasets/golden/resume-parser/sources/sample-clean.txt` with one synthetic resume (clean text format)
- [x] T035 [P] [US4] Create `datasets/adversarial/README.md` documenting the purpose and format for adversarial test cases
- [x] T036 [P] [US4] Create `evals/run_matrix.py` stub with docstring explaining Dataset × model matrix pattern
- [x] T037 [P] [US4] Create `evals/ts_protocol.py` stub with docstring explaining TS-1–TS-8 harness purpose
- [x] T038 [US4] Update `README.md` with directory purpose table (one line per top-level directory explaining what goes there)

**Checkpoint**: User Story 4 complete — directory layout navigable and self-documenting.

---

## Phase 7: User Story 5 - TypeScript Notebook Parity (Priority: P3)

**Goal**: TypeScript template notebook runs and produces a trace in Langfuse.

**Independent Test**: Open TS template notebook, run all cells, verify trace in Langfuse.

- [x] T039 [P] [US5] Create TypeScript tracing module in `src/typescript/src/tracing.ts` — configure OTel + Langfuse from env vars, export setup function
- [x] T040 [P] [US5] Create `src/typescript/src/index.ts` barrel export
- [x] T041 [P] [US5] Create `src/typescript/tsconfig.json` for the TS source package
- [x] T042 [US5] Create TypeScript template notebook in `notebooks/typescript/template-hello-trace.nnb` — config block (modelId, datasetPath, langfuseProject, outputDir), tracing setup, demo LangChain.js call, result display
- [x] T043 [US5] Validate: run TS template notebook in VS Code, verify trace in Langfuse

**Checkpoint**: User Story 5 complete — TypeScript notebook → Langfuse trace.

---

## Phase 8: User Story 6 - Kotlin Notebook Support (Priority: P3)

**Goal**: Kotlin notebook runs with pre-installed kernel, can resolve LangChain4j deps.

**Independent Test**: Open Kotlin template notebook, select Kotlin kernel, run cells.

- [x] T044 [US6] Verify Kotlin kernel appears in `jupyter kernelspec list` output (already installed in Dockerfile at T010)
- [x] T045 [US6] Create Kotlin template notebook in `notebooks/kotlin/template-hello-trace.ipynb` — parameters cell (modelId, langfuseProject), `@file:DependsOn` for LangChain4j, hello-world Kotlin cell, print result
- [x] T046 [US6] Validate: open Kotlin template notebook, select Kotlin kernel, run cells — verify execution succeeds and `@file:DependsOn` resolves

**Checkpoint**: User Story 6 complete — Kotlin kernel works, dependencies resolve inline.

---

## Phase 9: Polish & Cross-Cutting Concerns

**Purpose**: Documentation, cleanup, and validation of all acceptance criteria together.

- [x] T047 [P] Add `tsconfig.json` at project root referencing `src/typescript/tsconfig.json`
- [x] T048 [P] Create `.devcontainer/devcontainer-lock.json` with Feature digest pins
- [x] T049 Run full quickstart.md validation (all 9 scenarios) and document results
- [x] T050 Final dependency audit: confirm zero floating ranges in `pyproject.toml`, `package.json`, `build.gradle.kts`, `mise.toml`

---

## Dependencies & Execution Order

### Phase Dependencies

- **Phase 1 (Setup)**: No dependencies — can start immediately
- **Phase 2 (Foundational)**: Depends on Phase 1 completion — BLOCKS all user stories
- **Phase 3 (US1)**: Depends on Phase 2 — validates the devcontainer itself
- **Phase 4 (US2)**: Depends on Phase 2 — can run in parallel with Phase 3
- **Phase 5 (US3)**: Depends on Phase 2 — can run in parallel with Phase 3/4
- **Phase 6 (US4)**: Depends on Phase 1 only — can run in parallel with Phase 2
- **Phase 7 (US5)**: Depends on Phase 2 + T004 (npm deps)
- **Phase 8 (US6)**: Depends on Phase 2 (Kotlin kernel in Dockerfile)
- **Phase 9 (Polish)**: Depends on all user stories complete

### User Story Dependencies

- **US1 (Boot)**: Independent — validates Phase 2 output
- **US2 (Python trace)**: Independent of US1 but needs devcontainer running
- **US3 (Network guard)**: Independent — pure Python, no sidecar dependency
- **US4 (Directory)**: Independent — can even precede Phase 2 (just file creation)
- **US5 (TS notebook)**: Independent of US2 but same pattern
- **US6 (Kotlin notebook)**: Independent — needs kernel from Dockerfile only

### Parallel Opportunities

Within Phase 1: T002–T008 all run in parallel (different files)
Within Phase 2: T014–T016 run in parallel (different scripts)
Across phases: US3, US4 can start as soon as Phase 2 is underway (US3 needs only pytest; US4 needs only directories)
US2 and US5 are parallel (Python vs TS, same pattern, different files)

---

## Parallel Example: Phase 1

```bash
# All of these touch different files — fully parallel:
Task T002: "Create mise.toml"
Task T003: "Create pyproject.toml"
Task T004: "Create package.json"
Task T005: "Create build.gradle.kts"
Task T006: "Create .gitignore"
Task T007: "Create .editorconfig"
Task T008: "Create README.md"
```

## Parallel Example: Phase 4 (US2) + Phase 5 (US3)

```bash
# These have no file overlap — can run in parallel:
Task T026: "Create tracing.py" (US2)
Task T030: "Create conftest.py socket guard" (US3)
Task T031: "Create test_network_guard.py" (US3)
```

---

## Implementation Strategy

### MVP First (Phase 1 + 2 + US1 + US2)

1. Complete Phase 1: Directory scaffold + config files
2. Complete Phase 2: Devcontainer boots with all services
3. Complete US1: Validate boot (proves devcontainer works)
4. Complete US2: Template notebook produces a trace (proves framework works)
5. **STOP and VALIDATE**: Clone fresh, open devcontainer, run notebook, see trace

### Incremental Delivery

1. MVP (above) → Framework is usable for Python notebook testing
2. Add US3 → Network isolation proven → Safe for automated test suites
3. Add US4 → Golden datasets scaffolded → Ready for first real test project
4. Add US5 → TypeScript parity → Cross-language testing enabled
5. Add US6 → Kotlin support → Full tri-language coverage
6. Polish → Documentation, final audit → Ready for team onboarding

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] label maps task to specific user story for traceability
- Total: 50 tasks across 9 phases
- The Dockerfile (T010) is the critical-path item: it installs mise, Python, Node, Java, Kotlin kernel — if it fails, nothing else works
- Langfuse compose (T011) is the second critical item: all tracing depends on it
- The template notebooks (T028, T042, T045) are the "proof of life" deliverables
