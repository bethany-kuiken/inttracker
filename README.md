# int-tracker — Claude Code plugin

Pulls the Intake-tracker tickets assigned to you into Claude Code, lets you
checkbox-select which to take on (auto-claiming them to **In Progress**), and
when you finish one, automatically advances the card to **Ready to QA**.

## Install

```
/plugin marketplace add bethany-kuiken/int-tracker
/plugin install int-tracker@int-tracker
```

On install you'll be asked for three values (stored per-user; the token goes in
your OS keychain, never the repo):

| Setting | Example |
|---|---|
| **Intake API base URL** | `https://intake-alpha-bay.vercel.app` |
| **Intake shared secret** | the `x-ingest-secret` value (sensitive) |
| **Your assignee handle** | `jimmy` |

## Use

```
/int-tracker:int-bug          # pull bugs assigned to you (default 10)
/int-tracker:int-bug 5        # pull up to 5
/int-tracker:int-feature      # pull feature requests assigned to you
```

You'll get a checkbox list of your tickets — tick the ones you want. The picked
tickets move to **In Progress** and Claude starts working them. When Claude
finishes and verifies a ticket, it appends `{"ref":"..."}` to `.intake/done.jsonl`;
a `Stop` hook reports it and the card moves to **Ready to QA** for you to QA.

## How it works

```
/int-bug ──GET /api/tickets (your stack)──▶ checkbox select ──POST /api/status in_progress──▶ work
                                                                                                │
   .intake/done.jsonl  ◀── Claude appends {"ref":"…"} when a ticket is done & verified ◀────────┘
        │
   Stop hook ──scripts/report-done.sh──▶ POST /api/status ready_to_qa ──▶ card → Ready to QA
```

`.intake/` (active + done state) is local and gitignored.
