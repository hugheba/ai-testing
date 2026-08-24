# Implementation Plan: Project Structure & Devcontainer

**Branch**: `20260824-114046-project-structure-devcontainer` | **Date**: 2026-08-24 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `specs/20260824-114046-project-structure-devcontainer/spec.md`

## Summary

Scaffold the AI testing framework project: a devcontainer (from ref-devcontainer
pattern) with Langfuse v3 as a sidecar, multi-language support (Python/TS/Java+Kotlin),
parameterized notebook templates with pre-wired OTel tracing, network isolation guard,
golden dataset structure, and a self-documenting directory layout. The deliverable is
a "clone and go" developer experience where tracing flows within 5 minutes of opening.

## Technical Context

**Language/Version**: Python 3.14 (via mise), Node 24 (via mise), Java GraalVM CE 25
(via mise), Kotlin 2.4 (via mise)

**Primary Dependencies**:
- Python: pydantic-ai, pydantic-evals, langchain, langchain-aws, langgraph,
  opentelemetry-sdk, opentelemetry-exporter-otlp, langfuse, genai-prices,
  papermill, kotlin-jupyter-kernel
- TypeScript: langchain, @langchain/aws, @langchain/langgraph,
  @opentelemetry/sdk-node, @opentelemetry/exporter-trace-otlp-http, langfuse
- Java/Kotlin: langchain4j, langgraph4j, opentelemetry-sdk (via Gradle)

**Storage**: Langfuse (Postgres + ClickHouse + MinIO) — devcontainer sidecar only,
bind-mounted to `.langfuse/data/`

**Testing**: pytest (Python), vitest (TS if needed), JUnit (Java/Kotlin). Socket-level
network guard in conftest.py.

**Target Platform**: Developer workstation (macOS/Linux) via devcontainer. No
deployment target — this is a local-first testing framework.

**Project Type**: Multi-language testing framework / lab (notebooks + library + eval harness)

**Performance Goals**: Devcontainer boot < 5 minutes. Template notebook execution < 30s.
No production latency targets (this is a testing tool, not a deployed service).

**Constraints**: Local-first (no cloud SaaS). All data on host filesystem.
Exact-pinned dependencies. Network-isolated by default.

**Scale/Scope**: Single developer or small team. 3-5 test projects active
concurrently (Langfuse project isolation).

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Status | Notes |
|-----------|--------|-------|
| I. Measurement Over Intuition | ✅ PASS | Framework enables measurement; no threshold decisions in scaffold |
| II. Deterministic First | ✅ PASS | Evaluation harness is deterministic (pydantic-evals) |
| III. Synthetic Data Only | ✅ PASS | Golden datasets will be synthetic; no real PII in scaffold |
| IV. Network Isolation | ✅ PASS | Socket guard in conftest.py; `AWS_EC2_METADATA_DISABLED=true` |
| V. Parameterized Notebooks | ✅ PASS | Template notebooks with parameters cell; Papermill-executable |
| VI. Cache Completeness | ✅ N/A | No caching layer in scaffold (added per test project) |
| VII. Cost Transparency | ✅ PASS | genai-prices in deps; usage accumulator in tracing module |
| VIII. Langfuse Sidecar | ✅ PASS | Bind-mount, default creds, per-project isolation, forwarded port |
| IX. Framework Stack | ✅ PASS | LangChain + LangGraph + pydantic-ai + OTel → Langfuse; LangSmith disabled |
| X. Eval Coverage | ✅ N/A | Dimensions activated per test project, not in scaffold |
| XI. AgentCore | ✅ N/A | Agent runtime deferred; LangGraph available locally |
| XII. Vector Testing | ✅ N/A | TS protocol harness stub in evals/; activated when needed |

**Gate decision**: PASS — no violations. Proceed to Phase 0.

## Project Structure

### Documentation (this feature)

```text
specs/20260824-114046-project-structure-devcontainer/
├── plan.md              # This file
├── spec.md              # Feature specification
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output
├── quickstart.md        # Phase 1 output
├── contracts/           # Phase 1 output (if applicable)
├── checklists/
│   └── requirements.md  # Spec quality checklist
└── tasks.md             # Phase 2 output (/speckit.tasks)
```

### Source Code (repository root)

```text
ai-testing/
├── .devcontainer/
│   ├── .env                        # All pinned versions (digest, apt, mise, sidecars)
│   ├── Dockerfile                  # Base image + mise + kotlin-jupyter-kernel
│   ├── devcontainer.json           # Features, ports, extensions, lifecycle hooks
│   ├── devcontainer-lock.json      # Feature digest pins
│   ├── docker-compose.yml          # app + langfuse + postgres + clickhouse + redis + minio
│   └── scripts/
│       ├── devcontainer-phase.sh   # Lifecycle runner (from ref-devcontainer)
│       ├── postcreate.d/
│       │   ├── 000-mise-trust.sh
│       │   ├── 001-install-deps.sh         # uv sync + npm ci
│       │   └── 002-verify-kernels.sh       # Python + Kotlin kernel check
│       └── poststart.d/
│           └── 001-verify-langfuse.sh      # Health-check Langfuse sidecar
├── .langfuse/
│   └── data/                       # Bind-mounted Langfuse state (gitignored)
│       ├── postgres/
│       ├── clickhouse/
│       ├── minio/
│       └── redis/
├── src/
│   ├── python/
│   │   └── ai_testing/
│   │       ├── __init__.py
│   │       ├── schemas/            # Shared Pydantic models
│   │       │   └── __init__.py
│   │       ├── evaluators/         # Deterministic evaluators
│   │       │   └── __init__.py
│   │       ├── parsers/            # LLM extraction (LangChain + pydantic-ai)
│   │       │   └── __init__.py
│   │       ├── costing/            # Token → $ conversion
│   │       │   └── __init__.py
│   │       └── tracing.py          # OTel → Langfuse setup (one import)
│   ├── typescript/
│   │   ├── src/
│   │   │   ├── tracing.ts          # OTel → Langfuse setup for TS
│   │   │   └── index.ts
│   │   ├── package.json
│   │   └── tsconfig.json
│   └── java/
│       ├── build.gradle.kts
│       ├── settings.gradle.kts
│       └── src/main/kotlin/        # Kotlin source (LangChain4j)
├── notebooks/
│   ├── python/
│   │   └── template-hello-trace.ipynb
│   ├── typescript/
│   │   └── template-hello-trace.nnb
│   └── kotlin/
│       └── template-hello-trace.ipynb
├── datasets/
│   ├── golden/
│   │   └── resume-parser/
│   │       ├── cases.yaml
│   │       └── sources/
│   └── adversarial/
│       └── README.md
├── evals/
│   ├── run_matrix.py
│   └── ts_protocol.py
├── tests/
│   ├── conftest.py                 # Socket guard (network isolation)
│   └── unit/
│       └── test_network_guard.py   # Guard's own test (proves it fires)
├── specs/
├── .specify/
├── pyproject.toml                  # uv-managed, exact-pinned
├── uv.lock                         # Committed lockfile
├── package.json                    # Root TS deps
├── package-lock.json               # Committed lockfile
├── tsconfig.json
├── mise.toml                       # Python, Node, Java, Kotlin, Gradle, uv
├── mise.lock
├── .gitignore
├── .editorconfig
└── README.md
```

**Structure Decision**: Multi-language testing framework with language-isolated source
trees (`src/python/`, `src/typescript/`, `src/java/`) sharing a common `notebooks/`
and `datasets/` directory. This keeps each language's build system independent while
datasets and eval results are cross-language.

## Complexity Tracking

No constitution violations to justify. Structure follows existing ref-devcontainer
patterns without introducing new complexity.
