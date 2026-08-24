#!/usr/bin/env bash
# Verify Jupyter kernels are registered (Python + Kotlin)
set -euo pipefail

# Activate the project venv if it exists (jupyter is a dev dependency installed there)
if [[ -f "/workspace/.venv/bin/activate" ]]; then
  source /workspace/.venv/bin/activate
fi

# Check if jupyter is available
if ! command -v jupyter &>/dev/null && ! python -m jupyter --version &>/dev/null 2>&1; then
  echo "⚠ jupyter not found — run 'uv sync' first (001-install-deps.sh must succeed)"
  echo "  Skipping kernel verification."
  exit 1
fi

echo "Checking registered Jupyter kernels..."
jupyter kernelspec list

echo ""
echo "Verifying Python kernel..."
if jupyter kernelspec list 2>/dev/null | grep -q "python3"; then
  echo "✓ Python kernel registered"
else
  echo "✗ Python kernel NOT found"
  exit 1
fi

echo ""
echo "Verifying Kotlin kernel..."
if jupyter kernelspec list 2>/dev/null | grep -qi "kotlin"; then
  echo "✓ Kotlin kernel registered"
else
  echo "⚠ Kotlin kernel not found — attempting fix..."
  python -m kotlin_kernel fix-kernelspec-location 2>/dev/null || true
  python -m kotlin_kernel add-kernel 2>/dev/null || true
  if jupyter kernelspec list 2>/dev/null | grep -qi "kotlin"; then
    echo "✓ Kotlin kernel registered (after fix)"
  else
    echo "✗ Kotlin kernel registration FAILED"
    echo "  Ensure Java is on PATH: java --version"
    java --version 2>&1 || echo "  Java not found!"
    exit 1
  fi
fi
