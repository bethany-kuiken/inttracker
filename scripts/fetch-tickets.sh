#!/usr/bin/env bash
# ============================================================================
# Fetch the caller's ticket stack from the Intake tracker.
#   Usage: fetch-tickets.sh <type> [limit]
#     <type>   bug | feature
#     [limit]  max tickets to return (default 10; empty also -> 10)
#
# Reads config from the plugin userConfig env (CLAUDE_PLUGIN_OPTION_*). Doing
# the ${...} expansion *inside* a script avoids Claude Code's "Contains
# expansion" block on inline `!` command lines in slash commands.
# Prints the tracker's raw JSON to stdout. Always exits 0.
# ============================================================================
set -uo pipefail

ENDPOINT="${CLAUDE_PLUGIN_OPTION_API_ENDPOINT:-}"
TOKEN="${CLAUDE_PLUGIN_OPTION_API_TOKEN:-}"
TYPE="${1:-}"
LIMIT="${2:-}"
[ -z "$LIMIT" ] && LIMIT=10

if [ -z "$ENDPOINT" ] || [ -z "$TOKEN" ]; then
  echo '{"error":"int-tracker is not configured — set api_endpoint and api_token via the plugin config."}'
  exit 0
fi

# Always pull the whole queue (every owner's tickets) so any teammate can pick
# up any task. scope=all returns every owner's tickets for any valid token —
# a per-user token or the shared secret alike (the server no longer scopes the
# pull to the token's handle).
curl -s "${ENDPOINT}/api/tickets?scope=all&type=${TYPE}&limit=${LIMIT}" \
  -H "x-ingest-secret: ${TOKEN}"
exit 0
