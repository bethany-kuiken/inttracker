# int-tracker — How to use the plugin

A walkthrough for using the **int-tracker** Claude Code plugin: install it, pull
the whole Intake ticket queue (any teammate can pick up any task), choose what to
work on, and let completions report themselves back to the tracker.

---

## 1. Install

### Easiest: generate a token at `/connect`

Open your Intake tracker's **`/connect`** page (e.g.
`https://intake-alpha-bay.vercel.app/connect`), enter your handle, and click
**Generate token**. You'll get a personal API token (shown once) and a
ready-to-paste block that adds the marketplace and installs + configures the
plugin in one go. Run it in your terminal (they're `claude …` CLI commands) —
done. Skip to section 2.

### Manual

```
/plugin marketplace add bethany-kuiken/inttracker
/plugin install int-tracker@int-tracker
```

The first command registers this repo as a plugin marketplace; the second
installs the `int-tracker` plugin from it.

On install you'll be prompted for two values. They're stored **per-user** — the
token goes in your OS keychain, never in the repo.

| Setting | What it is | Example |
|---|---|---|
| **Intake API base URL** | The tracker's API host, no trailing slash | `https://intake-alpha-bay.vercel.app` |
| **Intake API token** | Your personal token from `/connect`, or the shared secret (sensitive) | `intk_…` |

> Either token pulls the **whole queue** (`scope=all`) — any teammate can pick up
> any task. A personal token is **revocable** on the tracker's `/connect` page.

To change either of these later, re-run the plugin's configuration from
`/plugin` → manage → int-tracker.

---

## 2. Commands

There are two commands — one per ticket type. Both take an optional count.

| Command | What it pulls | Default count |
|---|---|---|
| `/int-tracker:int-bug` | The whole bug queue | 10 |
| `/int-tracker:int-bug 5` | Up to 5 bugs | 5 |
| `/int-tracker:int-feature` | The whole feature-request queue | 10 |
| `/int-tracker:int-feature 3` | Up to 3 feature requests | 3 |

> Tip: in the prompt box you can usually type just `/int-bug` and Claude Code
> will resolve it to the namespaced `int-tracker:int-bug`.

---

## 3. The workflow, step by step

1. **Run a command** — e.g. `/int-tracker:int-bug`. The plugin fetches the whole
   open queue for that ticket type live from the tracker
   (`GET /api/tickets?scope=all`).
2. **Pick your tickets** — Claude shows a **checkbox list**, one row per ticket
   (`REF — title (severity)` for bugs, `REF — title (N asked)` for features).
   Tick the ones you want to take on now. Nothing happens until you choose.
   - If there's nothing in the queue, Claude tells you so and stops.
3. **Auto-claim** — each ticket you pick is moved to **In Progress** in the
   tracker (`POST /api/status` → `in_progress`), and recorded locally in
   `.intake/active.json`.
4. **Work the tickets** — Claude starts on the first selected ticket, using its
   title/description as the task, and works through them with you.
5. **Auto-report on completion** — when Claude finishes a ticket **and verifies
   it**, it appends one line — `{"ref":"<REF>"}` — to `.intake/done.jsonl`.
6. **Stop hook flushes** — when the session stops, a `Stop` hook runs
   `report-done.sh`, which POSTs each completed ref to the tracker
   (`POST /api/status` → `ready_to_qa`). The card moves to **Ready to QA** for
   you to QA. Sent refs are recorded in `.intake/done.sent` so nothing is
   reported twice.

### Flow at a glance

```
/int-bug ──GET /api/tickets?scope=all──▶ checkbox select ──POST /api/status in_progress──▶ work
                                                                                            │
   .intake/done.jsonl  ◀── Claude appends {"ref":"…"} when a ticket is done & verified ◀────┘
        │
   Stop hook ──scripts/report-done.sh──▶ POST /api/status ready_to_qa ──▶ card → Ready to QA
```

---

## 4. Local state (`.intake/`)

The plugin keeps a small amount of state in a gitignored `.intake/` folder in
your project:

| File | Purpose |
|---|---|
| `.intake/active.json` | Tickets you've claimed and are working on |
| `.intake/done.jsonl` | One `{"ref":"…"}` line per finished+verified ticket |
| `.intake/done.sent` | Refs already reported to the tracker (dedup guard) |

This folder is local-only and never committed.

---

## 5. Status lifecycle

A ticket moves through the tracker like this:

```
In the queue  ──(you pick it)──▶  In Progress  ──(done & verified)──▶  Ready to QA
```

- **In Progress** happens the moment you tick a ticket in the checkbox list.
- **Ready to QA** happens automatically once Claude verifies the work and the
  Stop hook reports it.

---

## 6. Troubleshooting

**"I have no new tickets" but I expect some.**
Make sure you passed a high enough count (default 10), and that tickets are
actually in the "new" / "requested" state. (The pull is the whole queue via
`scope=all`, so it isn't filtered to any one person.)

**Nothing moved to Ready to QA after I finished.**
The card only advances after Claude writes the done line **and** the session's
Stop hook runs. If the tracker was briefly unreachable, the hook logs
`could not report <REF> … will retry next time` — it retries on the next Stop,
so just let a later session flush it. Already-sent refs in `.intake/done.sent`
are never re-posted.

**A ticket got claimed but I didn't finish it.**
That's fine — it stays In Progress in the tracker. Nothing is reported as Ready
to QA until the done line is written, which only happens on genuine completion.

**Auth / 401 errors.**
Your token is wrong, expired, or revoked. If it's a personal token, generate a
fresh one on the tracker's `/connect` page; otherwise re-run the plugin's config
(`/plugin` → manage → int-tracker) with the current `x-ingest-secret` value.

**The commands don't show up.**
Confirm the marketplace was added (`/plugin marketplace add bethany-kuiken/inttracker`)
and the plugin installed (`/plugin install int-tracker@int-tracker`). Then look
for `int-tracker:int-bug` / `int-tracker:int-feature` in the slash-command list.

---

## 7. What gets sent where

| Action | Request |
|---|---|
| Fetch the queue | `GET /api/tickets?scope=all&type=bug\|feature&limit=<n>` |
| Claim a ticket | `POST /api/status` `{ "external_ref": "<REF>", "status": "in_progress" }` |
| Report completion | `POST /api/status` `{ "external_ref": "<REF>", "status": "ready_to_qa" }` |

Every request carries your token (personal or shared) in the `x-ingest-secret`
header. It lives in your OS keychain; it is never written to the repo or to
`.intake/`. `scope=all` returns every owner's tickets — the whole queue — for any
valid token.
