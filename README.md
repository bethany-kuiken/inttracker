# int-tracker — Claude Code plugin

Pulls the whole Intake-tracker ticket queue into Claude Code — any teammate can
pick up any task — lets you checkbox-select which to take on (auto-claiming them
to **In Progress**), and when you finish one, automatically advances the card to
**Ready to QA**.

## Install

Configure the plugin with the tracker's **shared secret** as the API token — the
whole-queue pull (`scope=all`) only works with the shared secret. A per-user
token from `/connect` is scoped by the server to its own handle and won't return
the full queue.

**Install:**

```
/plugin marketplace add bethany-kuiken/inttracker
/plugin install int-tracker@int-tracker
```

You'll be asked for two values (stored per-user; the token goes in your OS
keychain, never the repo):

| Setting | Example |
|---|---|
| **Intake API base URL** | `https://intake-alpha-bay.vercel.app` |
| **Intake shared secret** | the shared `x-ingest-secret` (sensitive) — required for the whole-queue pull |

## Use

```
/int-tracker:int-bug          # pull the bug queue (default 10)
/int-tracker:int-bug 5        # pull up to 5
/int-tracker:int-feature      # pull the feature-request queue
```

You'll get a checkbox list of the open queue — tick the ones you want. The picked
tickets move to **In Progress** and Claude starts working them. When Claude
finishes and verifies a ticket, it appends `{"ref":"..."}` to `.intake/done.jsonl`;
a `Stop` hook reports it and the card moves to **Ready to QA** for you to QA.

## How it works

```
/int-bug ──GET /api/tickets?scope=all──▶ checkbox select ──POST /api/status in_progress──▶ work
                                                                                            │
   .intake/done.jsonl  ◀── Claude appends {"ref":"…"} when a ticket is done & verified ◀────┘
        │
   Stop hook ──scripts/report-done.sh──▶ POST /api/status ready_to_qa ──▶ card → Ready to QA
```

`.intake/` (active + done state) is local and gitignored.
