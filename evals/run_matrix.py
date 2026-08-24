"""Matrix evaluation runner: Dataset × [model list] → comparative report.

This is the primary eval artifact of the framework (Constitution Principle I).
Same prompt, same inputs, multiple models, one comparative report with accuracy
and cost per model.

Usage:
    python evals/run_matrix.py --dataset datasets/golden/resume-parser/cases.yaml \
                               --models haiku-4.5,nova-lite \
                               --project resume-parser

Produces:
    - Per-model accuracy metrics (field-level P/R/F1)
    - Per-model cost (tokens × price via genai-prices)
    - Comparative table
    - Traces in Langfuse under the specified project
"""

# Stub — implementation in a future spec (resume-parser test project)


def main() -> None:
    """Run the evaluation matrix."""
    raise NotImplementedError(
        "Matrix runner not yet implemented. "
        "See specs/ for the resume-parser test project spec."
    )


if __name__ == "__main__":
    main()
