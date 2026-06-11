#!/usr/bin/env bash
# ============================================================================
# Claim a ticket: move it to "In Progress" in the Intake tracker.
#   Usage: claim.sh <external_ref>
#
# Reads config from the plugin userConfig env (CLAUDE_PLUGIN_OPTION_*) so the
# shared secret never appears on a command line. Always exits 0 — a tracker
# hiccup must never trap the Claude session.
# ============================================================================
set -uo pipefail

ENDPOINT="${CLAUDE_PLUGIN_OPTION_API_ENDPOINT:-}"
TOKEN="${CLAUDE_PLUGIN_OPTION_API_TOKEN:-}"
REF="${1:-}"

[ -z "$ENDPOINT" ] && { echo "int-tracker: not configured; cannot claim."; exit 0; }
[ -z "$REF" ]      && { echo "int-tracker: no ticket ref given; nothing to claim."; exit 0; }

code="$(curl -s -o /dev/null -w '%{http_code}' -X POST "${ENDPOINT}/api/status" \
  -H "x-ingest-secret: ${TOKEN}" \
  -H 'content-type: application/json' \
  -d "{\"external_ref\":\"${REF}\",\"status\":\"in_progress\"}" 2>/dev/null)"

if [ "$code" = "200" ]; then
  echo "int-tracker: claimed ${REF} -> In Progress"
else
  echo "int-tracker: could not claim ${REF} (HTTP ${code:-?})"
fi
exit 0
