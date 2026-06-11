---
description: Pull the feature requests assigned to me in the Intake tracker, pick which to take on, and start working them.
argument-hint: "[count]"
allowed-tools: Bash(curl:*), Bash(mkdir:*), Write, Read
disable-model-invocation: true
---

You are helping me work through **feature request** tickets assigned to me in the Intake tracker.
My handle is `${CLAUDE_PLUGIN_OPTION_USER_HANDLE}`.

Here is my current feature stack, fetched live from the tracker:

!`curl -s "${CLAUDE_PLUGIN_OPTION_API_ENDPOINT}/api/tickets?assignee=${CLAUDE_PLUGIN_OPTION_USER_HANDLE}&type=feature&limit=$ARGUMENTS" -H "x-ingest-secret: ${CLAUDE_PLUGIN_OPTION_API_TOKEN}"`

Using the JSON above:

1. If `count` is 0, tell me I have no new feature requests assigned and stop.
2. Otherwise, **ask me which to take on now using a multi-select (checkbox) question** — one option per ticket from `summary`, labeled `REF — title (N asked)` using its `count`. Do not continue until I make a selection.
3. For each ticket I select, **claim it** (move it to In Progress) by POSTing its `ref`:
   ```bash
   curl -s -X POST "${CLAUDE_PLUGIN_OPTION_API_ENDPOINT}/api/status" \
     -H "x-ingest-secret: ${CLAUDE_PLUGIN_OPTION_API_TOKEN}" \
     -H 'content-type: application/json' \
     -d '{"external_ref":"<REF>","status":"in_progress"}'
   ```
4. Ensure a `.intake/` directory exists (`mkdir -p .intake`) and write the selected tickets (their `ref` and `title`) to `.intake/active.json`.
5. Then help me build the selected features, starting with the first.

**Reporting completion — important:** When you have finished a feature **and verified it**, append exactly one line to `.intake/done.jsonl`:

```
{"ref":"<REF>"}
```

A `Stop` hook reads that file and reports it back to the tracker, which moves the card to **Ready to QA**. Only write the done line once the work is genuinely complete and verified.
