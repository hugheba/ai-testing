#!/usr/bin/env bash
# Install Python and Node dependencies
set -euo pipefail

echo "Installing Python dependencies (uv sync)..."
uv sync
echo "✓ Python dependencies installed"

echo ""
echo "Registering Python venv as Jupyter kernel..."
/workspace/.venv/bin/python -m ipykernel install --user --name ai-testing --display-name "Python (ai-testing)"
echo "✓ Python kernel registered"

echo ""
echo "Installing Node dependencies..."
npm install
echo "✓ Node dependencies installed"
