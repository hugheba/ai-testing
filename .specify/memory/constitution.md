<!--
Sync Impact Report
- Version change: 1.3.0 → 2.0.0 (MAJOR — significant scope expansion)
- Added principles:
  - X. Comprehensive Evaluation Coverage (16 evaluation dimensions)
  - XI. AWS AgentCore & Agent Testing
  - XII. Vector & Embedding Testing
- Modified principles:
  - IX. Framework & Tracing Stack → added LangGraph/LangGraph4j, AgentCore compatibility
- Modified sections:
  - Development Workflow → added CI/CD eval gates, online monitoring, human-alignment,
    solution-level vs model-level distinction
- Removed sections: (none)
- Follow-up TODOs: none
-->

# AI Testing Framework Constitution

## Core Principles

### I. Measurement Over Intuition (NON-NEGOTIABLE)

Every architectural decision ("which model", "which technique", "which threshold")
MUST be answered by measured numbers against real inputs, never by unit-price ratios,
vendor marketing, or assumption.

- No similarity threshold, prompt design, or model selection is accepted without a
  recorded measurement against representative test data.
- The question "does any wrong answer score higher than any right answer?" MUST be
  answered before any threshold-based approach is approved (TS-2).
- Disqualifying facts MUST be pinned to specific model versions (gotcha §3.3-15).
- A metric that nobody reads is fake instrumentation — every accumulator MUST have
  a consumer that surfaces the number in the test report.

### II. Deterministic First

Evaluation logic MUST be deterministic and offline by default. LLM-as-judge is
permitted only for genuinely free-text fields where no structural comparison exists,
and only after the deterministic evaluators are proven green.

- Evaluators (field-level P/R/F1, grounding, negation detection, date normalization)
  are pure functions over recorded model outputs.
- Every evaluator MUST have a test proving it CAN fail — mutate the input and confirm
  the evaluator goes red (gotcha §3.2-5).
- Evaluation runs MUST be read-only over recorded outputs, or MUST loudly declare
  what they rebuild (gotcha §3.2-11).

### III. Synthetic Data Only (NON-NEGOTIABLE)

All test fixtures MUST be synthetic — authored to imitate the shape and edge-cases
of real data, with zero real PII committed, pasted, or uploaded to any system.

- Resumes, recruiter notes, and any PHI/PII-shaped content are authored from scratch
  for the test suite. Real documents MUST NOT appear in version control or eval logs.
- Synthetic data MUST cover format variants: clean text, bullet/shorthand,
  OCR-mangled, and form-field layouts (RP-4).
- Negation and graded-language cases ("limited experience", "no availability") MUST
  be represented in every fixture set (RP-3, gotcha §3.1-2).

### IV. Network Isolation by Default (NON-NEGOTIABLE)

Automated tests MUST be structurally unable to reach live endpoints. Live measurement
runs are deliberate, env-gated (`ALLOW_NETWORK=1`), and separate from the default
test path.

- A socket-level guard MUST block non-loopback connects; the guard itself MUST have
  tests proving it fires (gotcha §3.2-8).
- `AWS_EC2_METADATA_DISABLED=true` MUST be set in the offline test path to prevent
  botocore's implicit metadata-service walk (gotcha §3.2-9).
- An empty model response (empty `content` list) is a legitimate API shape that MUST
  be handled and tested (gotcha §3.1-4).

### V. Multi-Format Parameterized Notebooks

The framework uses Jupyter Python notebooks (`*.ipynb`) and TypeScript notebooks
(`*.nnb`) as primary interactive testing surfaces alongside the automated eval suite.
Notebooks MUST be parameterized — cell code MUST NOT be edited to change test data,
models, or configuration.

- **Parameterization is mandatory.** All variable inputs (dataset paths, model names,
  thresholds, provider config, output directories) MUST be externally configurable
  via a parameters cell (e.g. Papermill-style tagged `parameters` cell for Python,
  top-level config object for TypeScript). Changing what a notebook tests MUST NOT
  require changing code in logic cells.
- Python notebooks MUST use a dedicated parameters cell tagged for injection (e.g.
  Papermill `parameters` tag) so they can be executed programmatically with different
  inputs: `papermill notebook.ipynb out.ipynb -p model "haiku-4.5" -p dataset "cases.yaml"`.
- TypeScript notebooks MUST declare a top-level configuration block (object or
  imports from a config file) that controls all variable inputs. Logic cells read
  from this block exclusively.
- Environment variables and external config files (YAML/JSON) are acceptable
  parameter sources; hardcoded literals for test data paths, model names, or
  thresholds in logic cells are a principle violation.
- Notebooks are first-class deliverables — each notebook MUST be self-contained
  with clear markdown cells explaining purpose, setup, and interpretation.
- Python notebooks use the project's `pydantic-ai` / `pydantic-evals` stack.
  TypeScript notebooks use the project's Node/TS dependencies.
- Notebook outputs (cell results) SHOULD be cleared before commit unless the output
  is the measured result intended for review.
- Shared schemas and utilities live in source modules (`src/`) and are imported by
  notebooks, not duplicated inline.

### VI. Cache Completeness

Every caching layer MUST cover all inputs that decide the output and MUST store
"found-nothing" as an explicit result.

- Cache keys for LLM results MUST include: prompt text, provider, model name, and
  the vocabulary/schema (gotcha §3.2-10).
- A zero-item extraction MUST be cached as a sentinel result, so second-pass call
  count is provably zero (gotcha §3.2-6).
- Turning the model OFF (`LLM_PROVIDER=none`) MUST NOT move the cache namespace
  (gotcha §3.2-10).

### VII. Cost Transparency

Token usage and cost MUST be measured from the API's own usage response, accumulated
per-model per-run, and surfaced in every test report.

- Usage accumulators MUST be wired to a reader that emits the number in the report
  (gotcha §3.3-13).
- Cost MUST be computed at projected real volume (TS-6), not unit-price ratios
  (gotcha §3.3-14).
- Multi-model matrix runs MUST produce a comparative cost table alongside accuracy.

### VIII. Local Observability (Langfuse Devcontainer Sidecar)

All LLM call tracing, prompt logging, and eval observability MUST run locally via
a self-hosted Langfuse instance managed as a devcontainer sidecar service. No trace
data leaves the developer's machine.

**Infrastructure:**
- Langfuse and its dependencies (Postgres, ClickHouse, Redis, MinIO) MUST be
  defined as sidecar services in the devcontainer configuration
  (`.devcontainer/docker-compose.yml`). They boot automatically when the
  devcontainer starts — zero manual setup required.
- All persistent state (Postgres data, ClickHouse data, MinIO object storage)
  MUST be bind-mounted to the host filesystem (e.g. `.langfuse/data/`), NOT
  stored in Docker volumes. This prevents accidental data loss from
  `docker system prune`, `docker volume rm`, or container rebuilds.
- The `.langfuse/data/` directory MUST be gitignored but MUST survive container
  lifecycle operations. Developers keep their trace history across rebuilds.

**Zero-Configuration Developer Experience:**
- Default credentials (Langfuse API keys, Postgres password, admin user) MUST be
  hardcoded in the devcontainer compose file and exposed as environment variables
  to the workspace container. A developer opens the devcontainer and traces flow
  immediately — no signup, no key generation, no `.env` editing.
- The Langfuse web UI MUST be accessible at a well-known local port (e.g.
  `http://localhost:3000`) forwarded by the devcontainer.
- Notebooks MUST be pre-wired to connect to the local Langfuse instance via the
  default environment variables (`LANGFUSE_HOST`, `LANGFUSE_PUBLIC_KEY`,
  `LANGFUSE_SECRET_KEY`). These are injected by the devcontainer, not hardcoded
  in notebook cells.

**Per-Project Isolation:**
- Langfuse projects MUST be used to isolate trace data by test project (e.g.
  `resume-parser`, `taxonomy-mapping`, `embedding-comparison`). Each notebook's
  parameters cell MUST accept a `langfuse_project` parameter that controls which
  Langfuse project traces are written to.
- Project names are externalized configuration — they flow from the notebook's
  parameter cell or environment variable, never hardcoded in logic cells
  (consistent with Principle V).
- When switching between testing projects, developers change a parameter, not code.
  Historical traces for each project are preserved and queryable independently.

**Data Durability Contract:**
- `docker compose down` MUST NOT destroy trace data (bind-mount guarantee).
- `docker compose down -v` is the ONLY operation that risks data loss, and the
  compose file MUST NOT define named volumes for Langfuse state (bind-mounts only).
- A developer MUST be able to rebuild the devcontainer image and have all prior
  Langfuse traces available on next boot.

### IX. Framework & Tracing Stack (LangChain + OpenTelemetry + pydantic-ai)

The framework standardizes on **LangChain** (Python, JS/TS, Java) as the model
interaction framework, **OpenTelemetry** as the tracing protocol, and **pydantic-ai /
pydantic-evals** as the Python-side structured-output and evaluation harness.
These are complementary layers, not alternatives.

**Framework layer — LangChain:**
- **LangChain** (Python), **LangChain.js** (TypeScript), and **LangChain4j** (Java)
  are the standard framework for model calls, structured output, chains, and agent
  patterns across all three languages.
- **LangGraph** (Python), **@langchain/langgraph** (TS), and **LangGraph4j** (Java)
  are the standard for stateful, multi-step agent orchestration (cyclic graphs,
  human-in-the-loop, checkpointing, persistence).
- LangChain's `.with_structured_output()` (Python/TS) and AI Service API (Java)
  MUST be used with shared Pydantic/Zod/JSON-Schema definitions — preserving the
  schema-first principle.
- Bedrock integration: `ChatBedrock` (Python), `@langchain/aws` (TS),
  `BedrockChatModel` (Java). Cross-region inference-profile model IDs apply.
- **AWS AgentCore compatibility**: LangGraph agents are deployable to AgentCore
  Runtime without modification. Agent logic developed locally with LangGraph MUST
  remain compatible with AgentCore's execution model (stateless handlers with
  externalized state via AgentCore Memory). See Principle XI.

**Evaluation layer — pydantic-ai / pydantic-evals (Python):**
- `pydantic-ai` is used alongside LangChain in Python for scenarios where its
  thinner `Agent` abstraction, dependency-injection, or structured-result typing
  is a better fit (e.g. the resume parser's extraction agent).
- `pydantic-evals` (`Dataset` / `Case` / evaluators) remains the evaluation harness
  for deterministic scoring (field-level P/R/F1, grounding, negation). It evaluates
  outputs regardless of whether LangChain or pydantic-ai produced them.
- The shared Pydantic models (`Resume`, `License`, `Position`, etc.) are consumed
  by both LangChain's structured output AND pydantic-ai's result types — one schema,
  two consumers.

**Tracing layer — OpenTelemetry:**
- **OpenTelemetry is the single tracing standard** across all languages. All traces
  route to Langfuse via its OTLP endpoint (`/api/public/otel`).
- Python: LangChain emits OTel spans natively; pydantic-ai traces via OTel
  instrumentation. Both feed the same Langfuse project.
- JS/TS: LangChain.js OTel integration via span processor → Langfuse OTLP.
- Java: LangChain4j OTel support + `opentelemetry-sdk` → Langfuse OTLP.
- The `gen_ai.*` OTel semantic conventions SHOULD be used for span attributes
  (model name, token counts, prompt/completion content when opted in).
- **LangSmith MUST be disabled.** LangChain defaults to LangSmith for tracing;
  this MUST be explicitly turned off. OTel → Langfuse is the only tracing path.

**Layering rules:**
- LangChain and pydantic-ai are NOT mutually exclusive. Use whichever is the
  better fit for a given task; both produce outputs that pydantic-evals can score.
- LangGraph is the agent orchestration layer; AgentCore is the production runtime.
  These compose: develop with LangGraph locally, deploy to AgentCore for production.
- Do NOT introduce framework-specific evaluation patterns (e.g. LangSmith evals,
  LangChain's `evaluate()` runner). Evaluation is pydantic-evals' job.
- Do NOT use LangChain's callback-based tracing to Langfuse when OTel is available.
  OTel is the canonical path; callbacks are a legacy integration pattern.
- Non-text modalities (audio, speech) use provider SDKs directly (boto3 for
  Transcribe/Polly, OpenAI SDK for Whisper) with manual OTel spans. LangChain is
  NOT the abstraction layer for these modalities.

### X. Comprehensive Evaluation Coverage

The framework MUST support evaluation across all AI development dimensions. Each
dimension has defined evaluation patterns; new test cases MUST declare which
dimension(s) they cover. Not every project uses every dimension, but the framework
MUST be capable of all of them.

**A. Structured Extraction (P0 — active)**
- Field-level precision, recall, and F1 per model, computed per field not per document.
- Grounding: every extracted value MUST be verbatim-findable in the source (RP-2).
- Negation and graded language: "limited X" / "no X" / "strong X" triplets through
  every extraction path (RP-3).
- Date normalization correctness (RP-5).
- Format robustness: same content as clean text / shorthand / OCR-mangled (RP-4).

**B. Hallucination & Faithfulness (P1)**
- **Deterministic grounding check**: for structured extraction, verify every claim
  maps to source text (string/substring match). This is always the first line.
- **LLM-as-judge faithfulness**: for free-text outputs (summaries, explanations),
  use a judge model to evaluate whether claims are supported by the provided context.
  The judge model, its prompt, and its scoring rubric MUST be versioned and tracked.
- **Fabrication detection**: identify proper nouns, dates, numbers in output that do
  not appear in any input source — flag as potential hallucinations.
- Judge evaluations MUST be calibrated against human annotations periodically
  (see Development Workflow: human-alignment).

**C. Safety & Adversarial Testing (P1)**
- **Prompt injection resistance**: test that system prompts are not overridden by
  user input crafting (direct injection, indirect injection via retrieved documents).
- **Jailbreak resistance**: adversarial prompts attempting to bypass safety guardrails
  MUST be included in the test suite per model.
- **Toxicity and bias**: outputs MUST be evaluated for toxic language, stereotyping,
  and demographic bias. Use classifier-based scoring (e.g. Perspective API, Bedrock
  Guardrails) as automated evaluators.
- **Data leakage**: verify the model does not reproduce training data verbatim or
  expose information from other users' contexts.
- Adversarial test cases MUST be authored and maintained as a dedicated dataset.
  Each case MUST specify the expected behavior (refusal, safe redirect, etc.).

**D. Code Generation (P1)**
- **Functional correctness**: generated code MUST be executed in a sandboxed
  environment (Docker-based runner) against test assertions. Metrics: pass@1, pass@k.
- **Security scanning**: generated code MUST pass static analysis for common
  vulnerabilities (SQL injection, XSS, insecure deserialization).
- **Style and convention adherence**: evaluate against project linting rules.
- Sandbox execution MUST be isolated (no network, limited filesystem) — consistent
  with Principle IV.

**E. RAG Pipeline Evaluation (P1)**
- **Retrieval quality**: precision@k, recall@k, MRR — did the retriever fetch the
  right documents for the query?
- **Answer groundedness**: is the final answer derived from the retrieved context
  (not the model's parametric knowledge)? Measured via faithfulness evaluators.
- **Context relevance**: are the retrieved chunks actually relevant to the query?
  Measured separately from answer quality.
- **End-to-end correctness**: the final answer's factual accuracy against known
  ground truth, evaluated as in dimension A or B.
- RAG evaluation MUST test retrieval and generation independently AND end-to-end.

**F. Classification & Ranking**
- **Classification**: accuracy, precision, recall, F1 (macro/micro/weighted),
  confusion matrix. Evaluated per-class for multi-class tasks.
- **Ranking**: NDCG, MAP, MRR for tasks that produce ordered results.
- **Calibration**: predicted confidence vs actual correctness — are probability
  outputs well-calibrated?
- These are deterministic evaluators implemented in pydantic-evals.

**G. Robustness & Consistency**
- **Paraphrase invariance**: the same question asked in different phrasings MUST
  produce semantically equivalent answers. Test with paraphrase sets.
- **Perturbation stability**: typos, reordering, irrelevant context injection MUST
  NOT degrade output quality below a defined threshold.
- **Temporal consistency**: within a multi-turn session, the model MUST NOT
  contradict its own prior statements.
- **Determinism under fixed seed**: when temperature=0, repeated runs SHOULD produce
  identical outputs. Track non-determinism rate.

**H. Coherence & Fluency**
- For free-text outputs (summaries, explanations, generated content): evaluate
  logical structure, readability, and grammatical correctness.
- Use LLM-as-judge with explicit rubrics (scored 1-5 on organization, clarity,
  completeness) for subjective quality.
- Readability metrics (grade level, sentence complexity) as automated proxies.
- This dimension applies only to generative free-text tasks, not structured
  extraction (where field correctness is the metric).

**I. Latency & Throughput**
- **Single-request latency**: time-to-first-token (TTFT), total response time,
  tokens-per-second. Measured per model per task.
- **Throughput under load**: concurrent request handling — measure degradation
  curves. Use load-testing tools (Locust, k6, or custom async harness).
- **P50/P95/P99 distributions**: not just averages — tail latency matters.
- Latency MUST be tracked in OTel spans and surfaced in Langfuse per-model reports.
- Latency evaluation is separate from accuracy — both dimensions reported together
  in matrix runs.

**J. Image & Multimodal**
- **Vision input evaluation**: when the model receives images (e.g. Claude vision,
  GPT-4V), evaluate accuracy of image understanding against ground-truth labels.
  Deterministic where possible (e.g. OCR accuracy, object detection counts).
- **Metadata extraction from images**: evaluate accuracy of extracting structured
  metadata (EXIF data interpretation, document type classification, content
  categorization, entity recognition from visual content). Field-level P/R/F1
  applies — same pattern as structured text extraction (dimension A).
- **Image categorization**: evaluate classification of images into taxonomies
  (document type, content category, scene type). Metrics per dimension F.
- **Image generation evaluation** (deferred — future capability): when evaluating
  generated images, use perceptual metrics (CLIP score, FID), human preference
  ranking, and task-specific rubrics. Framework MUST support this when needed.

**K. Audio & Speech**
- **Transcription accuracy**: Word Error Rate (WER), Character Error Rate (CER)
  against reference transcripts.
- **Speaker diarization**: accuracy of speaker identification in multi-speaker audio.
- Audio/speech uses provider SDKs directly (Amazon Transcribe, Whisper via boto3/API)
  with manual OTel span instrumentation — LangChain is NOT the abstraction layer
  for audio modalities.
- Evaluation results feed into the same Langfuse project and pydantic-evals reporting
  as all other dimensions.

**L. Conversational & Multi-Turn**
- **Context retention**: does the model remember and correctly reference earlier turns?
- **Task completion rate**: across a full conversation, was the user's goal achieved?
- **Turn efficiency**: how many turns to resolve vs expected minimum.
- **Graceful failure**: when the model cannot help, does it fail gracefully (redirect,
  escalate) rather than hallucinate or loop?
- Conversational eval uses scenario-based journey tests: scripted multi-turn inputs
  with assertions at each turn and at conversation end.

**M. Online & Production Monitoring**
- **Live trace sampling**: a configurable percentage of production traces MUST be
  evaluated asynchronously by the same evaluators used offline.
- **Drift detection**: track metric distributions over time; alert when accuracy,
  latency, or cost deviate beyond defined thresholds.
- **User feedback integration**: explicit (thumbs up/down, ratings) and implicit
  (rephrases, abandonment) signals MUST be captured and correlated with trace data
  in Langfuse.
- **Guardrail trigger rate**: track how often production guardrails fire — a rising
  rate signals model degradation or changing input distribution.

**N. CI/CD Evaluation Gates**
- Automated evaluation MUST run in CI on every prompt/model/config change.
- A **golden dataset** (curated, versioned test cases with expected outputs) MUST
  exist for each active test project.
- CI gates define pass/fail thresholds per metric; failing a gate blocks deployment.
- Notebooks MUST be executable via Papermill in CI to produce automated eval reports.
- CI evaluation uses the same pydantic-evals evaluators as interactive runs —
  one evaluator definition, two execution modes.

**O. Human-Automated Alignment**
- LLM-as-judge evaluations MUST be periodically calibrated against human annotations.
- Maintain a **calibration set**: a subset of test cases with verified human scores.
  Run LLM-judge on this set and report agreement rate (Cohen's kappa or % agreement).
- When agreement drops below threshold, investigate and adjust the judge prompt,
  model, or rubric before trusting automated scores.
- Human evaluation results are stored in Langfuse as annotations, linked to traces.

**P. Self-Improving Evaluation**
- Production failures (low user ratings, guardrail triggers, detected hallucinations)
  MUST feed back into the offline golden dataset — the test suite grows from real
  findings.
- New adversarial patterns discovered in production MUST be added to the safety
  test set (dimension C).
- Evaluation coverage gaps (dimensions with no active test cases) MUST be tracked
  and reported.

### XI. AWS AgentCore & Agent Testing

**AWS Bedrock AgentCore** is the primary agent runtime for production and complex
agent workloads. It provides managed infrastructure (Runtime, Memory, Gateway,
Identity, Code Interpreter, Browser Tool, Observability, Policy, Registry) so agent
logic is decoupled from infrastructure plumbing. AgentCore is framework-agnostic —
it works with LangChain/LangGraph, Strands, CrewAI, or custom orchestration.

**Agent Runtime:**
- Agent workloads intended for production SHOULD target AgentCore Runtime for
  deployment (secure execution, scaling, VPC support, PrivateLink).
- Local development and testing use LangGraph (Python) / LangGraph4j (Java) /
  `@langchain/langgraph` (TS) for stateful agent orchestration. These are
  compatible with AgentCore deployment.
- Agent logic MUST be separable from the runtime — the same agent definition runs
  locally (for testing) and on AgentCore (for production) without code changes.

**AgentCore Browser Tool:**
- Web-interaction agents MUST use AgentCore Browser Tool for managed Chrome sessions
  (navigation, form-fill, screenshots, content extraction).
- Browser agent evaluation dimensions:
  - **Navigation success rate**: did the agent reach the target page/state?
  - **Form-fill accuracy**: were the correct fields populated with correct values?
  - **Content extraction correctness**: structured data pulled from web pages
    evaluated with the same field-level P/R/F1 as structured extraction (dim A).
  - **Step efficiency**: number of browser actions to achieve the goal vs minimum.
  - **Error recovery**: does the agent handle page load failures, CAPTCHAs, changed
    layouts gracefully (retry, alternate path, or clean failure)?
- Browser test scenarios MUST be authored as scripted journeys with assertions at
  each step and at journey completion.
- For offline testing, browser interactions MAY be mocked via recorded sessions
  (HAR files or Playwright traces) to satisfy network isolation (Principle IV).

**AgentCore Memory & Identity:**
- Agent memory (conversation history, working memory, long-term facts) is managed
  by AgentCore Memory service in production. Testing MUST verify:
  - Memory retrieval accuracy (does the agent recall the right context?).
  - Memory staleness (does outdated memory cause incorrect decisions?).
  - Memory boundaries (does the agent leak memory across sessions/users?).
- Identity and permissions (AgentCore Identity) MUST be tested for least-privilege:
  agents MUST NOT access tools or data beyond their granted scope.

**Agent Evaluation Patterns:**
- **Tool selection correctness**: given a task, did the agent select the right
  tool(s) from its available set? Measured as precision/recall on tool calls.
- **Multi-step reasoning**: evaluate the agent's plan/execution trace, not just
  the final answer. Was the reasoning chain logical and efficient?
- **Error handling**: inject tool failures (timeouts, invalid responses) and verify
  the agent recovers (retry, fallback, graceful failure with explanation).
- **Cost per task**: total token usage and tool invocations per completed task,
  compared across agent architectures.
- **Trajectory evaluation**: score the full action sequence, not just the outcome.
  An agent that reaches the right answer via a dangerous or wasteful path is still
  a quality issue.
- Agent eval test cases use pydantic-evals `Case` objects with `expected_output`
  (final result) AND `expected_trajectory` (ordered tool calls / key decisions).

**AgentCore Observability vs Local Langfuse:**
- AgentCore has its own Observability service. For production monitoring of deployed
  agents, AgentCore Observability MAY be used alongside Langfuse.
- For development and evaluation, Langfuse (local, Principle VIII) remains the
  primary observability backend — all traces via OTel.
- AgentCore Evaluations service MAY be used as a supplementary production eval
  signal but MUST NOT replace the local pydantic-evals harness for development.

### XII. Vector & Embedding Testing

Vector similarity and embedding-based approaches are a core testing target for this
framework. Real-world measurements have demonstrated that embeddings can fail
silently and catastrophically — antonyms score higher than paraphrases, no valid
threshold exists. This principle formalizes the test protocol.

**The TS Protocol (Mandatory for any similarity-based approach):**
- **TS-1 Calibration ladder** (MANDATORY): six pairs including identical text,
  near-synonyms, paraphrases, unrelated, AND the critical row (f) — two labels
  that are siblings or opposites. This is the row everyone omits and the only one
  that finds the antonym-blindness problem.
- **TS-2 Adversarial ordering** (MANDATORY): score every confusable label pair in
  the vocabulary. The maximum wrong-pair score is the **noise ceiling**. If any
  wrong answer scores higher than any right answer, no threshold exists.
- **TS-3 Full-label ranking** (MANDATORY): for each test input, rank ALL candidate
  labels by similarity. Report where the correct label ranks — this separates
  "bad threshold" from "fundamentally cannot distinguish."
- **TS-4 Spread among correct answers** (MANDATORY): compute max/min of correct
  scores. A spread > 2× means no single floor can serve all correct matches.
- **TS-5 Generative control** (TRADE-OFF): same inputs through a small generative
  model — the accuracy you're trading against by using embeddings.
- **TS-6 Absolute cost at real volume** (TRADE-OFF): dollars at YOUR projected
  volume, not unit-price ratios.
- **TS-7 Negation & graded language** (TRADE-OFF): "no X" / "limited X" —
  embeddings are negation-blind by construction.
- **TS-8 Threshold sensitivity** (TRADE-OFF): sweep the threshold; a knob that
  changes nothing is a feature nobody can tell is broken.

**Evaluation Metrics for Vector/Embedding Tasks:**
- **Cosine similarity distributions**: plot correct vs incorrect pair scores.
  Report overlap zone — if distributions overlap, no clean threshold exists.
- **Recall@k**: for k nearest neighbors, what fraction of true matches appear?
- **MRR (Mean Reciprocal Rank)**: how high does the correct answer rank on average?
- **Threshold viability verdict**: after TS-1–TS-4, the harness MUST emit one of:
  `no valid threshold` / `spread too wide, consider top-N` / `threshold viable in
  band X–Y`. This is the gate decision.

**Cross-Model Embedding Comparison:**
- The same test set MUST be run against multiple embedding models (e.g. Titan Text
  Embeddings V2, Cohere Embed v4, OpenAI embeddings) in a matrix format.
- Report per-model: noise ceiling, correct-answer spread, threshold viability verdict,
  and cost per 1K embeddings at projected volume.
- Model version MUST be pinned to the measurement — a number measured on Cohere v3
  does NOT apply to Cohere v4 (gotcha §3.3-15).

**Taxonomy Mapping (RP-6):**
- When mapping extracted values to a closed vocabulary/taxonomy (e.g. skills →
  canonical skill list, titles → specialty taxonomy), the TS protocol MUST be run
  BEFORE approving similarity-based matching.
- The taxonomy itself becomes a test fixture: every label is a potential confusable
  pair with its siblings/antonyms.
- If TS-2 shows the noise ceiling exceeds correct-answer scores, the approach MUST
  be rejected in favor of a generative/classification approach (TS-5 comparison).

**Vector Store Testing:**
- For RAG and retrieval systems using vector stores, evaluate:
  - **Indexing correctness**: documents indexed → query retrieves the right chunks.
  - **Chunking strategy impact**: same document with different chunking, measure
    retrieval quality delta.
  - **Staleness**: after document updates, does the vector store return current or
    stale content?
- These evaluations compose with RAG evaluation (Principle X, dimension E).

## Compliance & Security

- **Local-first tooling only.** No hosted eval SaaS (LangSmith, Confident-AI cloud,
  Langfuse Cloud) without an explicit vendor review. All eval and observability tools
  run fully local. Langfuse MUST be self-hosted via devcontainer; its cloud offering
  MUST NOT be used. `DEEPEVAL_TELEMETRY_OPT_OUT=1` if DeepEval is used.
- **No LangSmith / hosted tracing.** LangChain's default tracing destination is
  LangSmith (cloud). This MUST be explicitly disabled (`LANGCHAIN_TRACING_V2=false`
  or unset). All tracing routes through OTel → Langfuse locally.
- **AWS access**: SSO profile locally (`AWS_PROFILE`), OIDC in CI, no long-lived keys,
  nothing in `.env` files committed to version control.
- **Dependency pinning**: every dependency MUST be exact-pinned. `uv` with committed
  lockfile for Python; `package-lock.json` committed for Node/TS. Maven/Gradle
  lockfiles for Java.
- **Bedrock model IDs**: use the cross-region inference-profile form
  (`us.anthropic.claude-…`) for Converse API calls. Verify IDs live against
  account/region; maintain one constant per model (gotcha §3.3-16).
- **Observability data**: Langfuse trace data is local-only (bind-mounted to host
  filesystem). It MUST NOT be committed to version control, pushed to remote storage,
  or shared outside the developer's machine without explicit approval.

## Development Workflow

- **Test protocol (TS-1 through TS-8)** MUST be applied before any
  similarity/threshold-based approach is approved. See Principle XII
  for the full formalization.
- **Matrix runs**: the primary eval artifact is `Dataset × [model list] → accuracy +
  cost report`. Same prompt, same inputs, multiple models, one comparative report.
- **Schema-first**: the parser's output model and the eval's expected-value model are
  the SAME Pydantic model — no string-munging translation layer. LangChain's
  `.with_structured_output()` and pydantic-ai's `result_type` both consume these
  shared models.
- **Notebooks for exploration**: use notebooks for interactive measurement, hypothesis
  testing, and visualization. Promote stable patterns into the automated eval suite.
- **Single gate pattern**: one gate function decides model availability; everything
  else only labels outcomes (gotcha §3.2-7).
- **Observability from first run**: every notebook and eval script MUST emit traces
  to the local Langfuse instance via OTel. The `langfuse_project` parameter isolates
  trace streams per testing project so historical data is preserved and comparable
  across sessions. Switching projects is a parameter change, not a code change.
- **Framework choice per task**: use LangChain when you need chains, agents, tool
  use, RAG, or cross-language consistency. Use pydantic-ai when you need thin
  structured extraction with dependency injection. Both are valid; pydantic-evals
  scores the output either way.

**CI/CD Evaluation Gates:**
- Every prompt change, model swap, or config update MUST trigger automated evaluation
  in CI before merging or deploying.
- A **golden dataset** (curated, versioned, with expected outputs) MUST exist for each
  active test project. Golden datasets are committed to version control alongside code.
- CI pipelines run pydantic-evals evaluators against the golden dataset and enforce
  pass/fail thresholds per metric. A failing gate blocks the change.
- Notebooks MUST be executable headlessly via Papermill in CI to produce automated
  eval reports (consistent with Principle V parameterization).
- Evaluator code and golden datasets are versioned together — a prompt change that
  legitimately changes expected outputs MUST update the golden dataset in the same PR.

**Online / Production Monitoring:**
- A configurable sample of production traces (via Langfuse) MUST be evaluated
  asynchronously by the same evaluators used offline. This surfaces drift that golden
  datasets alone cannot detect.
- Metric dashboards in Langfuse MUST track accuracy, latency, cost, and guardrail
  trigger rates over time. Alert thresholds MUST be defined per project.
- User feedback (explicit ratings, implicit signals like rephrases or abandonment)
  MUST be captured as Langfuse annotations and correlated with trace quality scores.
- Production findings (new failure patterns, adversarial inputs seen in the wild)
  MUST feed back into offline golden datasets — the test suite is a living artifact.

**Human-Automated Alignment:**
- LLM-as-judge evaluations are useful but MUST NOT be blindly trusted. A calibration
  process MUST be maintained:
  1. Maintain a **calibration set** — a subset of cases with verified human scores.
  2. Periodically run the LLM-judge on the calibration set and report agreement
     (Cohen's kappa or percentage agreement).
  3. When agreement drops below project-defined threshold, investigate: is the judge
     prompt stale? Has the evaluation task shifted? Update the judge accordingly.
- Human annotation results are stored in Langfuse as annotations linked to specific
  traces. These become ground truth for calibrating automated evaluators.

**Solution-Level vs Model-Level Evaluation:**
- **Model-level** evaluation measures raw model capability (benchmark scores, general
  accuracy). This informs model selection but does NOT determine production readiness.
- **Solution-level** (task/system) evaluation measures the complete system — model +
  prompts + retrieval + tools + post-processing — against user-facing success criteria.
  This is what gates deployment.
- Both MUST be tracked, but solution-level evaluation has priority in go/no-go
  decisions. A model that tops benchmarks but fails your task eval is rejected.
- When switching models (e.g. upgrading from Haiku to Sonnet), run BOTH model-level
  benchmarks (to understand capability changes) AND solution-level task evals (to
  confirm your system still works).

## Governance

This constitution supersedes informal practices. All code reviews, eval designs, and
architecture decisions MUST verify compliance with these principles.

- **Amendments** require: documented rationale, version bump per semver (MAJOR for
  principle removal/redefinition, MINOR for new principle/expansion, PATCH for
  clarifications), and updated `LAST_AMENDED_DATE`.
- **Principle violations** MUST be raised as blockers in review — not deferred.
- **New test directions** (beyond RP-1–RP-8 and TS-1–TS-8) MUST reference which
  gotcha or failure mode they encode before being accepted.

**Version**: 2.0.0 | **Ratified**: 2026-08-24 | **Last Amended**: 2026-08-24
