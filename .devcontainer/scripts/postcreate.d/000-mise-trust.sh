#!/usr/bin/env bash
# Trust mise config and verify tools are installed
set -euo pipefail
echo "Trusting mise configuration..."
mise trust
echo "Verifying mise-managed tools..."
mise ls --current
echo "✓ mise tools verified"
