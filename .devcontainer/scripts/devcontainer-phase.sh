#!/usr/bin/env bash
# Runs a devcontainer lifecycle phase (postCreate/postStart) as a sequence of
# numbered scripts, logs output, and reports PASS/FAIL status.
#
#   devcontainer-phase.sh postcreate
#   devcontainer-phase.sh poststart
set -euo pipefail

PHASE="${1:-}"
if [[ -z "$PHASE" ]]; then
  echo "Usage: devcontainer-phase.sh <postcreate|poststart>" >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PHASE_DIR="${SCRIPT_DIR}/${PHASE}.d"

if [[ ! -d "$PHASE_DIR" ]]; then
  echo "[devcontainer-phase] No ${PHASE}.d directory found — skipping"
  exit 0
fi

LOG_DIR="/tmp/ai-testing-devcontainer"
mkdir -p "$LOG_DIR"
LOG_FILE="${LOG_DIR}/${PHASE}.log"

echo "═══════════════════════════════════════════════════════════════" | tee "$LOG_FILE"
echo " ai-testing devcontainer: ${PHASE}" | tee -a "$LOG_FILE"
echo " $(date -Iseconds)" | tee -a "$LOG_FILE"
echo "═══════════════════════════════════════════════════════════════" | tee -a "$LOG_FILE"

failures=0

for script in "$PHASE_DIR"/*.sh; do
  [[ -f "$script" ]] || continue
  step_name="$(basename "$script")"

  # Check DEVCONTAINER_SKIP env var for opt-out
  skip_id="${step_name%.sh}"
  if [[ "${DEVCONTAINER_SKIP:-}" == *"$skip_id"* ]]; then
    echo "[SKIP] $step_name (DEVCONTAINER_SKIP)" | tee -a "$LOG_FILE"
    continue
  fi

  echo "" | tee -a "$LOG_FILE"
  echo "── $step_name ──" | tee -a "$LOG_FILE"
  start_time=$(date +%s)

  if bash "$script" 2>&1 | tee -a "$LOG_FILE"; then
    elapsed=$(( $(date +%s) - start_time ))
    echo "[PASS] $step_name (${elapsed}s)" | tee -a "$LOG_FILE"
  else
    elapsed=$(( $(date +%s) - start_time ))
    echo "[FAIL] $step_name (${elapsed}s)" | tee -a "$LOG_FILE"
    failures=$((failures + 1))
  fi
done

echo "" | tee -a "$LOG_FILE"
echo "═══════════════════════════════════════════════════════════════" | tee -a "$LOG_FILE"
if [[ "$failures" -eq 0 ]]; then
  echo " ✓ ${PHASE} complete — all steps passed" | tee -a "$LOG_FILE"
else
  echo " ✗ ${PHASE} complete — $failures step(s) FAILED" | tee -a "$LOG_FILE"
fi
echo " Log: $LOG_FILE" | tee -a "$LOG_FILE"
echo "═══════════════════════════════════════════════════════════════" | tee -a "$LOG_FILE"

[[ "$failures" -eq 0 ]]
