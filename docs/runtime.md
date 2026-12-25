<!-- title: Runtime — sessions, supervision, and multi-device access -->
# Runtime

How an agent actually *runs* and stays reachable: persistent Claude Code sessions ("topics"),
supervised by systemd, driven from any device via Remote Control.

## Topics = sessions

A **topic** is one long-lived `claude --remote-control "<Display Name>"` process in an agent's home
directory. Each topic appears as its own entry in the Claude web/mobile session lists and is reachable
from every device at once — the same "one channel per subject" pattern you'd use in a chat app.

An agent can have several topics (e.g. a general one and a task-specific one). They're listed in the
brain's `deploy/topics.tsv` — a versioned `key<TAB>Display Name` registry.

## Supervision = systemd user units (no tmux)

Because Remote Control gives device access, there's no need for tmux. Each topic is a **systemd user
service** `claude-topic@<key>` that supervises the process directly:

- `Restart=always` → survives crashes.
- `loginctl enable-linger <user>` → the user's systemd runs at boot without an interactive login →
  survives reboot.
- The unit + registry are versioned in Git → portable.

Two details are baked into the unit because they bite otherwise:

- **pty:** Claude Code is a TUI — without a terminal it drops into non-interactive `--print` mode and
  exits. The unit runs it inside a pty via `/usr/bin/script -qfec "…" /dev/null`, staying foreground so
  systemd supervises Claude directly.
- **PATH + trust:** systemd's default PATH lacks `~/.local/bin` and `~/.local/node/bin`; the unit sets
  them. A headless Claude also blocks on the first-run "trust this folder?" prompt — pre-accept it once
  per agent home in `~/.claude.json` ([`README_AGENT.md`](../README_AGENT.md), section 5).

## The control surface = `claude-topic`

A single root-owned wrapper at `/usr/local/bin/claude-topic` drives the units. It's **root-owned** so
no agent can rewrite what another agent executes, and it's installed only by the explicit
[provisioning step](config-model.md) — never by the auto-sync.

```
claude-topic list                 # all topics: name, service state, sessionId, key
claude-topic urls                 # every topic's Remote Control URL (test them by hand)
claude-topic new "<Name>"         # register + start under systemd, key derived from the name
claude-topic new <key> "<Name>"   # the same with a key you choose
claude-topic key-for "<Name>"     # print the key `new` would derive; changes nothing
claude-topic rename <key> "<Name>"  # new name in registry AND app — forks: new sessionId, new link
claude-topic restart <key>        # systemctl restart — resumes the SAME conversation
claude-topic restart --new <key>  # explicit opt-in: start a FRESH conversation
claude-topic rotate <key>         # abandon the conversation, mint a NEW bridge id
claude-topic fork <key>           # same conversation, NEW sessionId + NEW bridge, history kept
claude-topic rotate-all           # rotate every enabled topic — a manual, fleet-wide reset
claude-topic stop <key>           # stop + disable the service (sessionId is kept)
claude-topic remove <key>         # unregister for good (registry + state + unit)
claude-topic archive <key>        # copy the conversation to ~/.config/agent/archive/, then remove
claude-topic status <key>         # service state + stored/live/derived sessionId + bridge URL
claude-topic status <key> --porcelain   # the same, as field<TAB>value lines, for machines
claude-topic remember <key>       # persist the running topic's live sessionId to state
```

The wrapper maps `key -> sessionId` in `~/.config/agent/topics.state`, so a restart does
`claude --resume <id> --remote-control '<Name>'` and comes back as the same conversation. It fails
fast rather than letting systemd fail-loop a topic: unknown keys are rejected before `systemctl` is
called, and a restart is refused when there's nothing to resume (no stored session ID, or one whose
transcript is missing) — both point you at `--new`, the only way to deliberately start blank. These
guards encode real incidents; keep them.

A few verbs carry costs worth knowing before you run them:

- **`new "<Name>"`** derives the key (accents folded, dashes, at most 40 characters) and skips any key
  that is registered, has a unit, or still holds a stored sessionId — reusing such a key would resume
  the old conversation. `key-for` prints what it would pick.
- **`rename`** forks. The app shows a new name only on a new session (a restart under another
  `--remote-control` name, or a `/rename` from outside, changes only the local name), so the wrapper
  changes and commits the registry row, writes the new title into the conversation, then forks: same
  history, new sessionId, **new link**, and a question pending in the session is lost. A stopped topic
  is refused. **A rename made in the Claude app is the cheaper way**: same link, no
  restart. The next `list`, `restart`, `stop`, `rotate` or `fork` copies that name into the registry
  and commits it (0.16.0); `list --json` only reads, and reports it as `app_name`.
- **`remove` does not keep the conversation.** The transcript stays on disk only until Claude Code's
  own cleanup deletes it (idle past `cleanupPeriodDays`, default 30). **`archive`** copies it first to
  `~/.config/agent/archive/<date>-<key>-<sid8>/`, which nothing cleans; restoring is by hand
  (`manage-agents`). Both are human-confirm steps.
- **`stop` and `remove` report what they could not stop.** They never kill anything themselves; when a
  process is still in the unit's cgroup afterwards (typically another user's — see below) they name it,
  and `remove` says "Gone for good" only when nothing was left.

### Long-running processes started from a topic

A topic is a systemd user unit, and everything it starts lives in that unit's cgroup — including a
process run as **another** Unix user, such as an unprivileged build user's dev server launched with
`sudo -u <builduser> … &`. The topic's own systemd manager cannot signal that process, so it survives
`stop` and `remove`, keeps the unit loaded, and the topic stays listed as if it were alive. Start such
servers in their own transient scope instead:

```
systemd-run --user --scope -- sudo -u <builduser> <command>
```

Not root's `systemd-run --uid=<builduser>`: that keeps root's supplementary group 0 in the process.

### The pointer goes stale on its own, and that is the hard part

The runtime — not the wrapper — mints sessionIds, and **re-keys them silently on `/clear` and on
compaction**. If `topics.state` is written only when a wrapper verb runs, then from the moment the
runtime forks, the stored pointer is stale and nothing says so. The next restart resumes the stale
branch, orphans everything said since, and **reports success**, because by its own definition it
succeeded. In the reference deployment this happened six times across two agents before anyone
noticed; the largest instance lost 8.5 MB and three days, and one was caused by a self-restart
armed specifically to demonstrate that restarting was safe.

Two mechanisms close it, and they are deliberately independent:

- **A `SessionStart` hook** (`claude-topic-session-hook`, root-owned, registered in each brain's
  `deploy/claude-settings.json`) writes the state at the instant the runtime creates an id.
  `SessionStart` fires for `startup|resume|clear|compact|fork`, every way the runtime mints an id. Register
  the hook without a matcher, as the template does, so a source added later is not missed.
- **`claude-topic run`** — the unattended path systemd re-enters on every restart — derives the
  live branch from disk and adopts it when the stored pointer is stale.

**Both identify the topic the same way: by the Remote Control bridge, never by configuration.**
The bridge is the durable identity a sessionId is not — the runtime re-keys the session on every
`/clear` but re-keys the bridge only when you deliberately start fresh — so *same bridge = same
topic*, and the newest transcript on that bridge is the live branch. Deriving from disk also means
it answers after a crash and at boot, when there is no live process to ask.

The hook's first version took the topic key from a systemd `Environment=TOPIC_KEY=%i` instead.
**Do not do this.** It was wrong in both directions: absent when needed (the units were running
from before the unit file changed, so twelve of twelve topics silently refused), and — worse —
present when not wanted, because a systemd `Environment=` is inherited by the entire process tree,
so any nested `claude` fires `SessionStart` carrying the topic's key and a *foreign* session id.
A binding that can be absent when you need it and present when you don't is not a binding.

The hook runs **detached**: `SessionStart` fires before the runtime has written the transcript, so
a synchronous hook loses the race by being early, and a wait long enough to win it would be paid
by every ordinary `claude` run that is not a topic at all.

**Order transcripts by mtime, not by the timestamp a transcript declares about itself.** That tree
is writable by the agent whose resume you are choosing, so a self-declared field is an instruction
from the data: a two-line file claiming a timestamp in 2099 wins outright. mtime defeats
pre-planting and nothing more — a file planted just before a restart gets mtime "now" for free.
That hole cannot be closed at this layer, so the control is **detection**: every adoption is
appended to `topics.rotated`, and the divergence check reports recent ones.

Finally: **watch the mechanism itself.** The hook was inert on every live topic for an afternoon
while every monitoring layer reported clean, because nothing asserted it was installed *and*
registered. Both halves fail silently on their own.

## `active` is not `reachable`

Preserving history was the wrapper's original whole job. One incident forced a second, competing
goal on it.

**The Remote Control bridge dies with the conversation, and nothing local can see it.** A topic can
be `active`, `enabled`, running under `Restart=always`, with a valid stored sessionId and a healthy
process — and its URL still answers *"session can't be found"* in the apps. The bridge id is
server-side state; `--resume` re-announces the id the session had, it does not re-establish a bridge
the server has already dropped. On 2026-08-06 the reference deployment came back from a reboot with
**11 of 12 topics `active` and unreachable**, and every check on the box was green.

So the honest statement of the limitation:

- `claude-topic urls` and `status` print what the session **announced**, not what the server still
  serves. There is no local probe that can tell the difference. **Opening the URL is the only proof.**
- `restart` is the wrong reflex here: it resumes the same conversation and therefore re-announces the
  same dead bridge. **`fork`** is the first fix: same conversation and history, new sessionId and new
  bridge id. **`rotate`** abandons the conversation and starts blank, for when the history is not worth
  keeping. Both append the old sessionId to `topics.rotated` first, so it stays addressable.
- The same holds for a second failure class, seen in the reference deployment on 2026-10-30/31 with
  nothing wrong on the host: every topic's transcript logged `Remote Control disconnected — Remote
  Control server rejected the request (HTTP 403)`, a restart re-hit the 403 within seconds, and `fork`
  fixed all of them. The `topic-management` skill carries the other topic traps (drift after a
  `/clear`, a restart dropping a pending question).

**At boot, topics plain-resume — nothing rotates (0.10.0).** Until 0.10.0 a `rotate-on-boot` unit
ran `rotate-all` at every boot, so every topic came back blank by design, on the premise that a
reboot killed the server-side bridge. On a current runtime that premise does not hold: the reference
deployment saw it twice on Claude Code 2.1.270 — once by a manual restore an hour after a reboot,
once at boot itself — and both times fifteen plain-resumed topics reconnected to their pre-reboot
bridge ids with full history. The vendor documents the mechanism —
`claude --resume` reconnects to the Remote Control session recorded in the conversation, and since
v2.1.232, when the server reports that session gone, Claude Code mints a replacement itself
(reachable, local context intact, remote scroll-back empty). The boot rotation was throwing history
away to obtain a bridge the runtime keeps. **This depends on runtime ≥ 2.1.232**; the vendor's own
"reconnect history" note shows that behaviour changed four times between 2.1.200 and 2.1.232.

Two things replace it. `claude-topic run` now waits for the API host to answer (120 s at most, then it warns and starts
anyway)
before exec'ing `claude` — a real HTTP status, not curl's `000` for "nobody answered", which passed the
wait until 0.15.0, and a probe that hangs counts towards the bound: with rotation gone, nothing else restarts a topic that came up before the
network and stayed alive with Remote Control off — the old boot unit was, by accident, that late-boot
retry. And **`claude-topic fork <key>`** is the recovery verb: `--resume <sid> --fork-session
--remote-control` copies the conversation under a new sessionId and mints a new bridge **with the
history uploaded** (observed in the reference deployment; not in the vendor's docs — which is why it
is a verb you run on purpose, not the boot path). The source sessionId is appended to
`topics.rotated` first. `rotate` stays for when the history is not worth keeping.

What nothing covers, stated plainly: a topic that comes back announcing its **old** bridge id while
the server has forgotten it — the client sees no failure, so no replacement is minted. That shape was
observed once, after a crash reboot on 2.1.224, and is the reason the boot rotation existed. Nothing
local can detect it (see the standing rule above). **After a reboot, open the apps.** A topic that
answers "session can't be found" gets `fork`. Anything that must survive anything belongs in the
brain repo or in memory, not in a conversation — the [memory model](memory.md) already asks that.

## Build, model and effort of a long-lived topic

A topic is resumed, not started, so three things do not follow a settings change by themselves:

- **Build.** A running topic keeps the Claude Code build it started with until it restarts
  (`readlink /proc/<pid>/exe` says which). New models state a minimum: Opus 5.6 and Sonnet 5.6 ask for
  2.1.354 or later.
- **Model.** `claude --resume` keeps the model the conversation was saved on, so a new default reaches new
  conversations, not existing topics. Switch an existing topic from the app's model control; `/model <name>`
  also writes the default into the live settings file, which then differs from the versioned copy.
- **Effort.** Levels are calibrated per model, and a level saved for one model does not carry to the next.
  Start from the default (`medium` on Opus 5.6) and raise it for the sessions that need it.

(Vendor's model-configuration page, read 2026-12-24.)

## Multi-device access = Remote Control

Every topic is reachable from claude.ai, the iOS/Android apps, and the desktop app — simultaneously.
This is the reason the happy path is Claude Code: you drive the same persistent agent from your phone
on the go and your laptop at the desk, with no extra gateway service to run, secure, and patch.

> One consequence to internalize: **anyone with the owner's Claude session can drive these agents** —
> and the privileged one can root the box by chat. That's why the privileged agent follows strict
> human-confirm gates and stays off broad content-ingesting integrations. See
> [`multi-agent-governance.md`](multi-agent-governance.md).

## Routines

Optional. `claude-routine` (root-owned at `/usr/local/bin/claude-routine`, installed by
`install-host-services`, needs `python3-yaml`) runs **scheduled headless Claude Code runs** under an
agent's own Unix user; installing it schedules nothing. A routine is `routines/<name>.md` in that
agent's brain: YAML frontmatter (`type: routine`, a systemd `OnCalendar` schedule, the model, the
built-in tools it may use — never Bash —, the exact MCP tool names, turn/budget/time limits), then the
prompt. The agent writes it; the `agent-routine` skill is the procedure.

**It runs only in the exact version root approved.** `approve` stores a root-owned copy of the bytes
whose sha256 the approver read; any later edit — by the agent, or arriving through kb-sync — puts the
routine back to "changed" and it does not run until approved again.

```
claude-routine new <agent> <name>               # as the agent: write a draft definition
claude-routine list --json                      # every agent's routines, state, next and last run
claude-routine show <agent> <name> --json       # text, sha256, approved text, recent runs
claude-routine log <agent> <name> <run_id>      # tail of one run's stream-json log
claude-routine approve <agent> <name> <sha256>  # root: approve exactly the bytes with that hash
claude-routine enable <agent> <name>            # root: write and start the timer
claude-routine disable <agent> <name>           # root: stop the timer, remove its units
claude-routine run-now <agent> <name>           # root: one run, now
claude-routine delete <agent> <name>            # root: units, approval and runs (the file is git's)
```

`enable` writes `routine-<agent>-<name>.service` and `.timer` into `/etc/systemd/system`; `run-now` writes
only the service unless the routine is already enabled
(`approve` rewrites them for an enabled routine) — the one place units are written outside
provisioning ([`config-model.md`](config-model.md)). Approvals and run records live under
`/var/lib/claude-routines`, not in git: a rebuilt box approves its routines again. Each run is `claude -p`
in an empty working directory, with hooks and auto-memory off and only the declared tools; it fails
unless the declared MCP servers are connected, no undeclared tool was called, and the reply ends with
`ROUTINE-STATUS: ok`. A failed run leaves the service failed, which `agentic-monitor` reports.

Without a console, approval is whoever has root. An enabled routine is an unattended writer: treat
`enable` as a human-confirm step, whoever types it.

**It conflicts with the shipped settings.** `exec` refuses to run while the agent's
`~/.claude/settings.json` has a non-empty `permissions.allow` or any `additionalDirectories`, or while
a `~/.claude/CLAUDE.md` exists: either would widen what was approved. The template
`deploy/claude-settings.json` ships an `allow` list (the agent's Node and `claude-topic`). An agent
provisioned from it unchanged cannot run routines — empty its `allow` list and re-provision first;
those commands then ask for permission in session.

## Bring-up recap

`provision-agent` reads the brain's `deploy/topics.tsv` and `enable --now`s each topic, so a freshly
provisioned agent comes up with its sessions live. Re-provisioning an agent that predates 0.10.0
removes its stale `rotate-on-boot` unit; the divergence check reports a leftover copy as drift.

Verify with `claude-topic list`; each key should be `active` with a session ID. Then verify the part
the box cannot verify for you: run `claude-topic urls` and **open one** in the apps. `active` is not
`reachable` — see above.
