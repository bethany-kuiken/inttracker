#!/usr/bin/env bash
# ============================================================================
# Stop hook: flush .intake/done.jsonl -> POST /api/status (ready_to_qa).
#
# When Claude appends {"ref":"LL-412"} to .intake/done.jsonl after finishing a
# ticket, this advances that card to "Ready to QA" in the tracker. Already-sent
# refs are recorded in .intake/done.sent so they're never posted twice.
#
# Reads config from the plugin userConfig env (CLAUDE_PLUGIN_OPTION_*). Always
# exits 0 — a tracker hiccup must never trap the Claude session.
# ============================================================================
set -uo pipefail

ENDPOINT="${CLAUDE_PLUGIN_OPTION_API_ENDPOINT:-}"
TOKEN="${CLAUDE_PLUGIN_OPTION_API_TOKEN:-}"
PROJECT="${CLAUDE_PROJECT_DIR:-$PWD}"
DONE_FILE="$PROJECT/.intake/done.jsonl"
SENT_FILE="$PROJECT/.intake/done.sent"

# Nothing to do if unconfigured or no completions recorded.
[ -z "$ENDPOINT" ] && exit 0
[ -f "$DONE_FILE" ] || exit 0

mkdir -p "$PROJECT/.intake"
touch "$SENT_FILE"

while IFS= read -r line || [ -n "$line" ]; do
  [ -z "$line" ] && continue
  # Extract the "ref" value without requiring jq.
  ref="$(printf '%s' "$line" | sed -n 's/.*"ref"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')"
  [ -z "$ref" ] && continue
  # Skip refs already reported.
  if grep -qxF "$ref" "$SENT_FILE" 2>/dev/null; then continue; fi

  code="$(curl -s -o /dev/null -w '%{http_code}' -X POST "$ENDPOINT/api/status" \
    -H "x-ingest-secret: $TOKEN" \
    -H 'content-type: application/json' \
    -d "{\"external_ref\":\"$ref\",\"status\":\"ready_to_qa\"}" 2>/dev/null)"

  if [ "$code" = "200" ]; then
    echo "$ref" >> "$SENT_FILE"
    echo "int-tracker: reported $ref -> Ready to QA" >&2
  else
    echo "int-tracker: could not report $ref (HTTP ${code:-?}); will retry next time" >&2
  fi
done < "$DONE_FILE"

exit 0
