# Data Model: Project Structure & Devcontainer

This spec is primarily an infrastructure/scaffold feature. The "data model" is the
directory layout, configuration files, and the relationships between them — not
application-domain entities.

## Entities

### DevcontainerConfig

The set of files that define the reproducible development environment.

| File | Purpose | Relationships |
|------|---------|---------------|
| `.devcontainer/devcontainer.json` | Editor integration (features, ports, extensions, hooks) | References docker-compose.yml, scripts/ |
| `.devcontainer/docker-compose.yml` | Service definitions (app + sidecars) | References Dockerfile, .env |
| `.devcontainer/Dockerfile` | Image build instructions | Consumes .env via build args |
| `.devcontainer/.env` | Single source of truth for all version pins | Consumed by Dockerfile + compose |
| `.devcontainer/devcontainer-lock.json` | Feature digest pins | Locked by devcontainer CLI |

### LangfuseSidecar

The observability stack running alongside the workspace.

| Component | Image | Bind-Mount Path | Port (host) |
|-----------|-------|-----------------|-------------|
| Langfuse | `langfuse/langfuse:3` | N/A (stateless) | 3100 |
| Postgres | `postgres:16-alpine` | `.langfuse/data/postgres/` | 5532 |
| ClickHouse | `clickhouse/clickhouse-server` | `.langfuse/data/clickhouse/` | 8223 |
| Redis | `redis:7-alpine` | `.langfuse/data/redis/` | 6479 |
| MinIO | `minio/minio` | `.langfuse/data/minio/` | 9100 |

### NotebookTemplate

Template notebooks that demonstrate the parameterized + traced pattern.

| Language | File | Kernel | Parameters |
|----------|------|--------|------------|
| Python | `notebooks/python/template-hello-trace.ipynb` | Python 3 | `model_id`, `dataset_path`, `langfuse_project`, `output_dir` |
| TypeScript | `notebooks/typescript/template-hello-trace.nnb` | TypeScript | `modelId`, `datasetPath`, `langfuseProject`, `outputDir` |
| Kotlin | `notebooks/kotlin/template-hello-trace.ipynb` | Kotlin | `modelId`, `datasetPath`, `langfuseProject`, `outputDir` |

### GoldenDataset

Versioned test data for a specific test project.

| Field | Type | Description |
|-------|------|-------------|
| project_name | string | Directory name under `datasets/golden/` |
| cases_file | YAML | pydantic-evals Dataset format (inputs + expected outputs) |
| sources_dir | directory | Raw input files (resumes, documents, etc.) |

### TracingConfig

Environment variables that wire OTel → Langfuse (injected by devcontainer).

| Variable | Value | Purpose |
|----------|-------|---------|
| `LANGFUSE_HOST` | `http://langfuse:3000` | Langfuse API base URL |
| `LANGFUSE_PUBLIC_KEY` | `pk-lf-dev-default` | Default project public key |
| `LANGFUSE_SECRET_KEY` | `sk-lf-dev-default` | Default project secret key |
| `OTEL_EXPORTER_OTLP_ENDPOINT` | `http://langfuse:3000/api/public/otel` | OTel OTLP endpoint |
| `LANGCHAIN_TRACING_V2` | `false` | Disable LangSmith |
| `AWS_EC2_METADATA_DISABLED` | `true` | Block botocore metadata walk |

## State Transitions

This scaffold has no runtime state machine. The only lifecycle is:

```
Fresh Clone → Container Build → Container Start → Ready
                                     ↓
                              (on rebuild: data preserved via bind-mounts)
```
