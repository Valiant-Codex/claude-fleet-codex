---
name: topic-management
description: Manage your own Remote Control topic sessions with the root-owned `claude-topic` wrapper — list, create, restart, stop, rename, remove, archive, fork, and recover a topic the app says it cannot find. Self-only, each agent manages its own topics; cross-agent work goes through the privileged agent. Use when the owner asks in session to add / rename / remove / archive / restart / list one of your topics; when a topic is active but unreachable, answers "session can't be found", or logs "Remote Control disconnected (HTTP 403)"; when status shows drift or "ALREADY SPLIT" after a /clear; when a topic says it "needs to sign in again" after a /login; when attaching or parking an MCP server; and before restarting a topic that may be waiting on a question.
type: skill
title: Topic Management
tags:
- skill
- topics
- remote-control
- systemd
- sessions
status: active
timestamp: 2026-12-02T00:00:00Z
---
# Topic Management

Your topic sessions — the conversations the owner opens from the web and mobile apps — are systemd
**user** services (`claude-topic@<key>`), each running `claude --remote-control "<Display Name>"` in a
pty. The control surface is `/usr/local/bin/claude-topic`: **root-owned**, run as yourself, no sudo.

It resolves *your own* brain repo from your Unix username (`kb-agent-*-$(id -un)`) and reads
`deploy/topics.tsv` there. That is the whole scoping mechanism — you cannot address another agent's
topics with it even by accident.

## Scope: your own topics only

**Each agent manages its own. Cross-agent is the privileged agent's.** If the owner asks you to touch
another agent's topic, say so and hand it over — do not try to reach it. The privileged agent drives
the same wrapper as that agent's Unix user (`manage-agents`).

## Commands

```bash
claude-topic list                       # name, state, sessionId, key (tell the owner the name, not the key)
claude-topic urls                       # every topic's Remote Control URL
claude-topic status <key>               # service state + stored/live/derived sessionId
claude-topic status <key> --porcelain   # the same as field<TAB>value lines, with a drift verdict
claude-topic new "<Display Name>"       # register + start, key derived from the name
claude-topic new <key> "<Display Name>" # the same with a key you choose
claude-topic key-for "<Display Name>"   # print the key `new` would derive; changes nothing
claude-topic rename <key> "<New Name>"  # new name in registry AND app: forks (new link; see Renaming)
claude-topic restart <key>              # resumes the SAME conversation
claude-topic restart --new <key>        # start a FRESH conversation (see below)
claude-topic stop <key>                 # stop + disable; state survives, resumable later
claude-topic remove <key>               # ⚠️ unregister for good — registry + state + unit
claude-topic archive <key>              # copy the conversation to ~/.config/agent/archive/, then remove
claude-topic fork <key>                 # same conversation and history, NEW sessionId and bridge
claude-topic rotate <key>               # abandon the conversation, get a NEW bridge id
claude-topic remember <key>             # record the running topic's live sessionId
```

Keys allow letters, digits, `.`, `_`, `-`. Neither a key nor a display name may start with `-`; the
wrapper refuses, because `claude` would parse it as a flag rather than as the value.

## Before any restart / stop / rotate / rename / remove / archive: is it *you*?

**The wrapper has no self-guard.** Nothing stops you from stopping or removing the very topic your
session is running in — and the process executing the command is the one being killed. The command
dies mid-flight, and for `remove` it can die *after* disabling the unit and *before* committing.

So check first, always:

```bash
sed -n 's|.*/claude-topic@\([^/]*\)\.service.*|\1|p' /proc/self/cgroup
```

That prints the key you are living in. If it matches the target, **stop and hand it to the owner** —
it can be run from another topic, or by the privileged agent. `urls`, `status` and `list --json` only
read, and `list` at most commits a name changed in the app: all are safe on yourself.

## Creating a topic

```bash
claude-topic new "Research (<Agent>)"
```

The key (`research-<agent>` here) is derived from the name: accents folded, dashes, at most 40
characters, with `-2`, `-3` added when the key is taken or still holds a stored sessionId. Give a key
yourself (`new <key> "<Name>"`) only when you have a reason to.

It registers the row, starts the unit, waits for the sessionId, and **commits `deploy/topics.tsv`
itself**. Do not stage or commit that file by hand. On any failure it rolls back both sides — registry
row and unit — so a half-built topic never survives.

Two things to say out loud to the owner before creating one, because neither is obvious:

- a topic is a **permanently-on session**, reachable from the web and mobile apps, restarted on boot;
- it costs context and money continuously, not per use.

If the key already has a stored sessionId, `new` **resumes** that old conversation instead of starting
blank — the wrapper warns, but read the output.

## Renaming

Use `claude-topic rename <key> "<New Name>"`. It changes the registry row, commits it, writes the new
title into the conversation, then forks: same history, NEW sessionId and NEW link. The app only shows
a new name on a new session (measured in the reference deployment: a restart with another
`--remote-control` name, or a `/rename` run from outside, changes only the local name).

Costs: the link changes, the old entry leaves the app's list, and a question pending in the session
is lost, so check it is not waiting first. A stopped topic is refused: start it, then rename.

A rename made in the Claude app also works, keeps the same link and restarts nothing: prefer it. It
survives restart and `/clear`. The registry follows it: the next `list`, `restart`, `stop`, `rotate` or
`fork` copies the app's name into the registry row and commits it. `list --json` never writes; it
publishes the app's name as `app_name`. The topic key never changes.

## Removing and archiving — human-confirm with the owner first

`remove` and `archive` are destructive and are **not** something to do on your own initiative. Show
`claude-topic status <key>` first, then wait for the owner's explicit go-ahead in session.

`remove` unregisters the row, clears the stored sessionId and disables the unit. The transcript stays
on disk only until Claude Code's own cleanup deletes it (conversations idle past `cleanupPeriodDays`,
default 30), and nothing resumes it meanwhile. `archive` first copies the conversation to
`~/.config/agent/archive/<date>-<key>-<sid8>/`, which nothing cleans, then removes the topic; use it
when the conversation may be wanted again. Bringing one back goes through the privileged agent
(`manage-agents`). Prefer `stop` when the intent is "not now": it disables the topic and keeps it
resumable.

## When a topic is active but the app says the session cannot be found

That is a dead bridge id, not a dead process — `restart` will not fix it, because the bridge id derives
from the resumed conversation, so a restart re-announces the same dead id. **Use `fork <key>` first**:
same conversation with its history, new sessionId and new bridge id. `rotate <key>` is for when the
history is not worth keeping: it abandons the conversation and starts blank. Both append the old
sessionId to `~/.config/agent/topics.rotated` first, so it stays readable on disk. Being `active` and
`enabled` does **not** mean reachable: open the URL.

The same fix applies to a topic whose transcript logs `Remote Control disconnected — Remote Control
server rejected the request (HTTP 403)` with nothing wrong on the host (all topics of the fleet,
2026-10-30/31): a restart re-hit the 403 within seconds, `fork` fixed every one. Find it by grepping
your transcripts for `Remote Control disconnected`; `status <key>` shows `bridge: <none — not on Remote
Control>`.

## Gotchas

- **`restart` refuses to start a blank conversation.** With no stored sessionId it captures the live
  one first, and rather than guess it errors out. `--new` is the deliberate override and **orphans the
  history**. Never reach for it just to clear an error.
- **`deploy/topics.tsv` must be committed**, and the wrapper does it for you. A topic living only in an
  uncommitted registry can be wiped by any `git checkout`, leaving the unit fail-looping on "no display
  name". If the wrapper warns that the commit was local-only, fix it before moving on.
- **If your repo already had unpushed commits**, the wrapper commits but deliberately does **not**
  push, so it doesn't publish unrelated half-finished work. Push it yourself when your tree is sane.
- **A dirty file can stop the sync silently.** If `topics.tsv` is left uncommitted and origin changes it too,
  the pull is refused, and your brain stays behind until someone cleans it, on a log line nobody reads.
- **Check `drift` before you restart anything.** `claude-topic status <key> --porcelain` prints a
  computed verdict: `no` means the stored pointer is the conversation you are actually having, `yes`
  means it is not and a restart would adopt the newer branch, `unknown` means it could not tell —
  which is **not** the same as clean. Do not read this out of the prose output with a regex; that is
  how a guardian ended up silently reporting healthy for a stopped topic.
- **After a `/clear`, `drift yes` is repaired with `remember <key>`, never a restart.** A cleared
  session writes no bridge line until its first message, so the stored pointer can stay on the
  pre-clear conversation. "Restart to adopt" would resume that old conversation and undo the `/clear`.
  `drift unanchored` means the topic is enabled with no stored pointer at all: a restart starts blank.
- **A restart drops a pending question.** If the topic is waiting on an `AskUserQuestion`, the
  conversation survives the restart but the question is silently gone and not re-asked; the agent reads
  "continue" as nothing to do. Answer it first, or tell the agent to re-ask after the restart.
- **Things read only at process start need a restart:** MCP servers, new sub-agent definitions, and
  credentials. A `/login` done in another session rewrites `~/.claude/.credentials.json` but the
  running topics keep the old token and answer "needs to sign in again" until each one is restarted.
- **Topics run the build they started with.** Different topics can be on different Claude Code
  versions at once. `readlink /proc/<pid>/exe` says which build a topic is really on.
- **Never restart a topic to "apply" a change you have not committed.** The unit re-reads the repo; an
  uncommitted change is not there.

## MCP servers are a standing context tax — park what you do not use

Every MCP tool **name** sits in the always-on context at roughly 16 to 25 tokens, whether or not you touch
that server. One ~546-tool server measured 8,824 tokens — 23% of a whole session — paid on every
session forever. `mcp-park` moves a server's definition between `~/.claude.json` (attached)
and `~/.config/agent/mcp-parked.json` (parked), atomically and **without ever printing it**: the
definition normally carries an API key.

Run it by its full path (it is not on PATH):

```bash
P=~/.claude/skills/topic-management/scripts/mcp-park
$P status <server>                  # attached / parked / not configured
$P on  <server> --restart <topic>   # attach, then restart so it loads
$P off <server> --restart <topic>   # park it again when the work is done
```

It sees only **user-scoped** servers (top-level `mcpServers` in `~/.claude.json`). A server defined
per project (under `projects.<dir>` in that file) reports "not configured" here; measure the context
cost from the directory the topic runs in, or it is under-reported.

The restart is what makes it take effect, which is why this lives here rather than in a skill of its
own. Afterwards, **open the topic's URL** — a restart cannot prove the bridge is still served.

## Validation

`claude-topic list` shows the topic `active` with a sessionId; `claude-topic urls` gives a URL that
actually opens; `git status` in your brain repo is clean afterwards.

## Related

- Use the `manage-agents` skill (privileged agent only) for the full agent lifecycle and cross-agent
  topic work.
- `deploy/topics.tsv` in your own repo is the versioned registry (the wrapper writes it, `rename`
  included; do not edit it by hand); `~/.config/agent/topics.state` holds the unversioned
  `key→sessionId` state.
