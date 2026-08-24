#!/usr/bin/env bash
# Health-check the Langfuse sidecar on every container start
set -euo pipefail

MAX_WAIT=60
INTERVAL=3
LANGFUSE_URL="${LANGFUSE_HOST:-http://langfuse:3000}"

echo "Waiting for Langfuse at ${LANGFUSE_URL}..."
elapsed=0
while [[ $elapsed -lt $MAX_WAIT ]]; do
  if curl -sf "${LANGFUSE_URL}/api/public/health" >/dev/null 2>&1; then
    echo "✓ Langfuse is healthy (${elapsed}s)"
    echo "  UI: http://localhost:3100"
    break
  fi
  sleep $INTERVAL
  elapsed=$((elapsed + INTERVAL))
done

if [[ $elapsed -ge $MAX_WAIT ]]; then
  echo "⚠ Langfuse did not become healthy within ${MAX_WAIT}s"
  echo "  Notebooks will run but tracing will not be available."
  echo "  Check: docker compose -f .devcontainer/docker-compose.yml logs langfuse"
  exit 0
fi

# Ensure MinIO bucket exists (required for Langfuse event storage)
echo ""
echo "Ensuring MinIO bucket 'langfuse' exists..."
if command -v mc &>/dev/null; then
  mc alias set localminio http://minio:9000 minioadmin minioadmin 2>/dev/null || true
  mc mb localminio/langfuse --ignore-existing 2>/dev/null || true
  echo "✓ MinIO bucket ready"
else
  # Use curl to check/create bucket via MinIO S3 API
  if curl -sf "http://minio:9000/langfuse/" -o /dev/null 2>/dev/null; then
    echo "✓ MinIO bucket exists"
  else
    curl -sf -X PUT "http://minio:9000/langfuse/" \
      -H "Authorization: AWS4-HMAC-SHA256" 2>/dev/null || \
    python -c "
import urllib.request
req = urllib.request.Request('http://minio:9000/langfuse/', method='PUT')
try:
    urllib.request.urlopen(req)
    print('  Bucket created')
except Exception as e:
    print(f'  Note: bucket may need manual creation via MinIO console at http://localhost:9101')
" 2>/dev/null
  fi
fi

exit 0
