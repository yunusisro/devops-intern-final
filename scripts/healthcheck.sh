#!/bin/sh
# healthcheck.sh [URL] - assert that URL returns HTTP 200 (default http://localhost:8080).
set -eu
# shellcheck disable=SC3040
(set -o pipefail) 2>/dev/null && set -o pipefail

URL="${1:-http://localhost:8080}"

if ! command -v curl >/dev/null 2>&1; then
  echo "FAIL: curl is required but not installed" >&2
  exit 2
fi

code=$(curl -s -o /dev/null -w '%{http_code}' --max-time 5 "$URL" || true)

if [ "$code" = "200" ]; then
  echo "OK: $URL returned HTTP 200"
  exit 0
fi

if [ -z "$code" ] || [ "$code" = "000" ]; then
  echo "FAIL: could not connect to $URL" >&2
else
  echo "FAIL: $URL returned HTTP $code (expected 200)" >&2
fi
exit 1
