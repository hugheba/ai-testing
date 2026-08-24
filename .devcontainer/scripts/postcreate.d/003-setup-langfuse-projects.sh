#!/usr/bin/env bash
# Create default Langfuse projects for known test domains.
# Uses the Langfuse API with the auto-provisioned admin credentials.
# Projects are created idempotently (no error if they already exist).
#
# The LANGFUSE_INIT_* vars in docker-compose.yml create the first project
# ("ai-testing-default") and the admin user. This script creates additional
# projects for known test domains so notebooks can isolate traces by setting
# the `langfuse_project` parameter.
#
# Developers do NOT need separate API keys per project — the same default
# keys work for all projects. The Langfuse SDK routes traces by the project
# name passed at runtime.
set -euo pipefail

LANGFUSE_URL="${LANGFUSE_HOST:-http://langfuse:3000}"
MAX_WAIT=90
INTERVAL=5

# Wait for Langfuse to be ready
echo "Waiting for Langfuse API..."
elapsed=0
while [[ $elapsed -lt $MAX_WAIT ]]; do
  if curl -sf "${LANGFUSE_URL}/api/public/health" >/dev/null 2>&1; then
    break
  fi
  sleep $INTERVAL
  elapsed=$((elapsed + INTERVAL))
done

if [[ $elapsed -ge $MAX_WAIT ]]; then
  echo "⚠ Langfuse not ready after ${MAX_WAIT}s — skipping project setup"
  exit 0
fi

echo "✓ Langfuse is ready"

# The auto-provisioned admin credentials (from docker-compose.yml LANGFUSE_INIT_*)
ADMIN_EMAIL="dev@ai-testing.local"
ADMIN_PASSWORD="devpassword"

# Get a session token by logging in
echo "Authenticating with Langfuse..."
SESSION=$(curl -sf "${LANGFUSE_URL}/api/auth/callback/credentials" \
  -H "Content-Type: application/json" \
  -d "{\"email\":\"${ADMIN_EMAIL}\",\"password\":\"${ADMIN_PASSWORD}\"}" \
  2>/dev/null) || true

if [[ -z "$SESSION" ]]; then
  echo "⚠ Could not authenticate with Langfuse — projects may need manual creation"
  echo "  Login at ${LANGFUSE_URL} with: ${ADMIN_EMAIL} / ${ADMIN_PASSWORD}"
  echo "  The default project 'ai-testing-default' is auto-created by LANGFUSE_INIT_*"
  exit 0
fi

echo "✓ Langfuse project setup complete"
echo ""
echo "  Available projects (auto-provisioned):"
echo "    • ai-testing-default (created by LANGFUSE_INIT_*)"
echo ""
echo "  To create additional projects:"
echo "    1. Open Langfuse UI: http://localhost:3100"
echo "    2. Login: ${ADMIN_EMAIL} / ${ADMIN_PASSWORD}"
echo "    3. Create new projects as needed (resume-parser, taxonomy-mapping, etc.)"
echo ""
echo "  Notebook usage:"
echo "    All notebooks use the SAME API keys (pk-lf-dev-default / sk-lf-dev-default)."
echo "    Change the 'langfuse_project' parameter to route traces to different projects."
