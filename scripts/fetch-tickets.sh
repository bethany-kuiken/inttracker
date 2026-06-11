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
HANDLE="${CLAUDE_PLUGIN_OPTION_USER_HANDLE:-}"
TYPE="${1:-}"
LIMIT="${2:-}"
[ -z "$LIMIT" ] && LIMIT=10

if [ -z "$ENDPOINT" ] || [ -z "$TOKEN" ] || [ -z "$HANDLE" ]; then
  echo '{"error":"int-tracker is not configured — set api_endpoint, api_token and user_handle via the plugin config."}'
  exit 0
fi

curl -s "${ENDPOINT}/api/tickets?assignee=${HANDLE}&type=${TYPE}&limit=${LIMIT}" \
  -H "x-ingest-secret: ${TOKEN}"
exit 0
