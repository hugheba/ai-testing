"""TS-1 through TS-8 evaluation harness (Constitution Principle XII).

Implements the reusable test protocol for any similarity/threshold-based approach.
Run this BEFORE approving vector-based matching for any task.

The organizing question:
  "Does any wrong answer score higher than any right answer?"
  If yes, no threshold exists and no tuning will create one.

Usage:
    python evals/ts_protocol.py --embeddings titan-v2 \
                                --labels datasets/golden/taxonomy/labels.yaml \
                                --inputs datasets/golden/taxonomy/test-inputs.yaml

Produces:
    - TS-1: Calibration ladder (6 pairs)
    - TS-2: Adversarial ordering (noise ceiling)
    - TS-3: Full-label ranking (per input)
    - TS-4: Spread among correct answers
    - Verdict: "no valid threshold" / "spread too wide" / "threshold viable in X–Y"
"""

# Stub — implementation in vector testing spec


def main() -> None:
    """Run the TS protocol harness."""
    raise NotImplementedError(
        "TS protocol harness not yet implemented. "
        "See Constitution Principle XII and specs/ for the vector testing spec."
    )


if __name__ == "__main__":
    main()
