# AI Testing Framework

A formal, repeatable testing framework for evaluating AI/LLM applications — comparing
models, measuring accuracy, tracking cost, and answering "which model, which technique"
by measurement instead of intuition.

## Getting Started

### Prerequisites

- Docker Desktop (or compatible container runtime)
- VS Code with the [Dev Containers](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-containers) extension
- An AWS account with SSO access (for Bedrock model calls)

### Setup

1. **Clone the repository:**
   ```bash
   git clone <repo-url> ai-testing && cd ai-testing
   ```

2. **Create your environment files:**
   ```bash
   # Build-time pins (rarely needs editing)
   cp .devcontainer/.env.example .devcontainer/.env

   # Runtime config (edit this one)
   cp .env.example .env
   ```

3. **Edit the root `.env`** — set your AWS profile and region:
   ```bash
   # Your AWS SSO profile name (from ~/.aws/config)
   AWS_PROFILE=my-sso-profile
   AWS_REGION=us-east-1

   # Default Langfuse project for traces (change anytime)
   LANGFUSE_PROJECT=ai-testing-default
   ```
   This file is loaded at runtime by notebooks and scripts. Change it anytime —
   no rebuild needed, just restart the notebook kernel.

4. **Authenticate AWS SSO (on your host, not in the container):**
   ```bash
   aws sso login --profile my-sso-profile
   ```

5. **Open in VS Code:**
   ```bash
   code .
   ```
   When prompted, click **"Reopen in Container"**. The devcontainer will:
   - Build the image (first time: ~3-5 minutes)
   - Start all services (Langfuse, Postgres, ClickHouse, Redis, MinIO)
   - Install Python and Node dependencies
   - Register Jupyter kernels (Python + Kotlin)

6. **Verify everything is working:**
   - Langfuse UI: http://localhost:3100
     - Login: `dev@ai-testing.local` / `devpassword`
   - Open `notebooks/python/template-hello-trace.ipynb`
   - Select the "Python (ai-testing)" kernel
   - Run all cells — you should see a trace appear in Langfuse

### Refreshing AWS Credentials

AWS SSO tokens expire (~12 hours). When you get a `NoCredentialsError`:

```bash
# Run on your HOST machine (not inside the container)
aws sso login --profile my-sso-profile
```

The container picks up the refreshed token immediately via the read-only `~/.aws` mount.
No container restart needed — just restart the notebook kernel.

### Switching AWS Profiles

Edit the root `.env` and change `AWS_PROFILE`, then restart the notebook kernel.
No container rebuild needed — it's loaded at runtime.

## Directory Structure

| Directory | Purpose |
|-----------|---------|
| `src/python/ai_testing/` | Python package — schemas, evaluators, parsers, costing, tracing |
| `src/typescript/src/` | TypeScript source — LangChain.js chains, tracing utilities |
| `src/java/src/main/kotlin/` | Kotlin/Java source — LangChain4j, LangGraph4j |
| `notebooks/python/` | Jupyter Python notebooks (`.ipynb`) — parameterized |
| `notebooks/typescript/` | TypeScript notebooks (`.nnb`) — parameterized |
| `notebooks/kotlin/` | Kotlin notebooks (`.ipynb` with Kotlin kernel) |
| `datasets/golden/` | Golden datasets per test project (versioned, committed) |
| `datasets/adversarial/` | Safety/adversarial test cases |
| `evals/` | Evaluation scripts (matrix runs, TS protocol harness) |
| `tests/` | Automated tests with network isolation guard |
| `specs/` | Feature specifications (speckit workflow) |
| `.devcontainer/` | Devcontainer config (Dockerfile, compose, lifecycle scripts) |
| `.langfuse/data/` | Langfuse persistent state (gitignored, survives rebuilds) |

## Services (devcontainer)

| Service | Port | Purpose |
|---------|------|---------|
| Langfuse Web | http://localhost:3100 | Trace UI, API |
| Langfuse Worker | (internal) | Processes trace queue → ClickHouse |
| Postgres | localhost:5532 | Langfuse metadata |
| ClickHouse | localhost:8223 | Langfuse analytics/traces |
| Redis | localhost:6479 | Langfuse queue |
| MinIO | localhost:9200 (API), :9201 (console) | Object storage |

## Notebook Workflow

All notebooks are parameterized — change what you test by changing parameters, not code.

```python
# Parameters cell (first code cell in every notebook)
model_id: str = "us.anthropic.claude-haiku-4-5-20251001-v1:0"
langfuse_project: str = "resume-parser"  # Routes traces to this Langfuse project
```

**Switching projects:** Change `langfuse_project` → traces route to a different bucket in Langfuse.

**Running headlessly:**
```bash
papermill notebooks/python/template-hello-trace.ipynb /tmp/output.ipynb \
  -p model_id "us.anthropic.claude-haiku-4-5-20251001-v1:0" \
  -p langfuse_project "my-experiment"
```

## Key Principles

- **Measurement over intuition** — every decision backed by measured numbers
- **Deterministic first** — evaluators are pure functions; LLM-judge only for free-text
- **Synthetic data only** — zero real PII in test fixtures
- **Network isolated** — automated tests cannot reach live endpoints
- **Parameterized notebooks** — change what you test by changing parameters, not code
- **Local observability** — Langfuse runs locally in the devcontainer, no cloud SaaS

## Stack

| Layer | Technology |
|-------|-----------|
| Framework | LangChain (Py), LangChain.js (TS), LangChain4j (Java/Kotlin) |
| Agents | LangGraph / LangGraph4j / AWS AgentCore |
| Structured Output | pydantic-ai + LangChain `.with_structured_output()` |
| Evaluation | pydantic-evals (deterministic) + LLM-as-judge (calibrated) |
| Tracing | Langfuse v4 (Python SDK CallbackHandler + OTel for TS/Java) |
| Notebooks | Jupyter (Python/Kotlin) + TypeScript Notebook |
| Version Management | mise (Python, Node, Java, Kotlin, Gradle, uv) |

## Langfuse Data Persistence

All Langfuse data is bind-mounted to `.langfuse/data/` on your host filesystem:
- `docker compose down` — data **preserved** ✅
- Rebuild devcontainer — data **preserved** ✅
- `docker compose down -v` — data **preserved** (no named volumes used) ✅
- Delete `.langfuse/data/` manually — data **lost** (only way to lose it)

## Constitution

See `.specify/memory/constitution.md` (v2.0.0) for the full set of 12 governing
principles and evaluation dimensions.

## References

- `specs/` — feature specifications (speckit workflow)
- `.specify/memory/constitution.md` — project governance and principles
