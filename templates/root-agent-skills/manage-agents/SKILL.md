---
name: manage-agents
type: skill
title: Manage Agents (create / manage / decommission)
description: Create, manage, put to sleep and decommission agents and their Remote Control topic sessions on the VPS. The privileged root-agent's lifecycle procedure — bot account + token, Unix user, provisioning via provision-agent, systemd topics, dormancy and clean removal. Use when the owner asks to add / change / remove an agent or its sessions; to make an agent dormant or wake one; to list, restart or fork another agent's topics; when another agent's topic answers "session can't be found"; to run or re-run provision-agent, including recovery on a new VPS; to rotate a bot token; and to change the fleet-agents roster.
tags:
- skill
- agents
- provisioning
- lifecycle
- systemd
- remote-control
status: active
timestamp: 2026-07-24T00:00:00Z
---
# Manage Agents

The privileged **root-agent** owns the full agent lifecycle on `<VPS_HOST>` (it has sudo; the other
agents do not). This is the actionable procedure; the deep model lives in
`references/agent-ops-and-portability.md`, `references/github-access.md`, and
`shared/policies/github-access-policy.md`. Read those for detail; this runbook sequences the whole job and
captures the gotchas that actually bite.

## When to use

The owner asks to **add**, **reconfigure**, or **remove** an agent, or to manage an agent's topic
sessions. First confirm the agent is justified (does the task deserve its own identity, bot, and blast
radius? — see the Claude Fleet Codex docs (`multi-agent-governance.md`)) and record a decision if it's a new agent.

## Prerequisites

- The root-agent runs as its Unix user with sudo.
- **Collaborator invites need org-admin**, which the root-agent's bot token does NOT have. So GitHub
  account creation, org PAT policy, and inviting the bot to repos are the **owner's** steps. The
  root-agent does everything on-box and can **accept** invites via the new bot's own token.

---

## CREATE a new agent

Naming: role `<ROLE>`, short name `<AGENT>` (the Unix user), brain repo
`<BRAIN>` = `kb-agent-<ROLE>-<AGENT>`, GitHub bot `<bot-username>`.

### (a) Owner-side GitHub steps — see `references/github-access.md`

The bot account, its email (Google Group `<AGENT>-agent@<your-domain>`), least-privilege repo access,
and the token all come from that runbook. Do it first: **do not duplicate those steps here.** Its
output is a working bot with a token to be restored on-box (step (c) fails fast without it).

### (a2) Seed the brain repo — `provision-agent` cannot invent it

**A brand-new brain repo is usually empty, and provisioning an empty repo produces a broken agent, quietly.**
`provision-agent` symlinks `~/CLAUDE.md → <BRAIN>/CLAUDE.md` (the brain's root bootstrap) and reads
`<BRAIN>/deploy/topics.tsv`; if the repo has neither, you get a **dangling** `~/CLAUDE.md` (the agent
boots with no bootstrap at all) and **zero topics enabled** (`[warn] no deploy/topics.tsv`).

So before step (c), scaffold the brain from `templates/kb-agent-template` and push it, with at minimum:

| Required | Why |
|---|---|
| `CLAUDE.md` (repo root) | the target of `~/CLAUDE.md` and the whole always-on contract; without it the agent has no bootstrap. The divergence check asserts it carries the gates, the untrusted-content rule and the autonomous-OK list |
| `deploy/topics.tsv` | the topic registry; without it no session is ever started |
| `deploy/claude-settings.json` | else `~/.claude/settings.json` is skipped (`[warn]`), leaving no allowlist |

Commit and push as the new bot (this is also the first real test that its token has write).

### (b) On-box: create the user and install the runtime

```bash
# 1. Unix user (NO sudo — only the root-agent has sudo) + linger so sessions survive reboot
sudo useradd -m -s /bin/bash -c "<AGENT>" <AGENT>
sudo loginctl enable-linger <AGENT>

# 2. Restore the bot token out-of-band (secret, never in git) — see the GitHub-access runbook step 6:
#    write ~<AGENT>/.config/gh/hosts.yml (mode 600), set git user.name/user.email from ~, run `gh auth setup-git`.

# 3. Runtime: install Node + Claude Code. If cloning from another agent for a deterministic, offline,
#    identical version:
#    NOTE: ~/.local/node is a SYMLINK — copy the DEREFERENCED real dir or you copy a dangling link.
sudo mkdir -p /home/<AGENT>/.local/bin /home/<AGENT>/.local/share
sudo cp -a "$(readlink -f /home/<other-agent>/.local/node)" /home/<AGENT>/.local/node
sudo cp -a /home/<other-agent>/.local/share/claude /home/<AGENT>/.local/share/claude
sudo ln -sf ../node/bin/node /home/<AGENT>/.local/bin/node
sudo ln -sf ../node/bin/npx  /home/<AGENT>/.local/bin/npx
sudo ln -sf ../node/bin/npm  /home/<AGENT>/.local/bin/npm
sudo ln -sf /home/<AGENT>/.local/share/claude/versions/<ver> /home/<AGENT>/.local/bin/claude
sudo chown -R <AGENT>:<AGENT> /home/<AGENT>/.local

# 4. Pre-accept trust + onboarding in ~/.claude.json (merge — preserve any existing login/auth!),
#    or a headless topic session exits in ~31 ms.
sudo -u <AGENT> -H python3 - <<'PY'
import json,os
p=os.path.expanduser('~/.claude.json'); d=json.load(open(p)) if os.path.exists(p) else {}
d['hasCompletedOnboarding']=True
pj=d.setdefault('projects',{}).setdefault(os.path.expanduser('~'),{})
pj['hasTrustDialogAccepted']=True; pj['hasCompletedProjectOnboarding']=True
json.dump(d,open(p,'w'))
PY
```

⚠️ **Then do the first interactive Claude login, before step (c).** `ssh <AGENT>@<VPS_HOST>` → `claude` → log
in with the owner's account → quit. If a topic first starts *unauthenticated*, it registers a sessionId that
never gets a transcript on disk, and every later `claude-topic restart` refuses to resume a conversation that
does not exist (`claude-topic restart --new <key>` repairs it).

### (c) Apply the rest with `provision-agent` — do NOT do it by hand

From your deployed infra clone (`~/github/<ORG>/infra/scripts/`), run:

```bash
ORG=<ORG> provision-agent <AGENT> <BRAIN>
```

It is idempotent (safe to re-run) and does everything git carries: clones the brain + `kb-agent-shared`
sibling, wires the symlinks (`shared`, `~/CLAUDE.md`, `~/.local/bin/claude-topic`), installs the
root-owned `claude-topic` wrapper + per-user systemd unit, materializes `~/.claude/settings.json` as a
real copy, enables linger, and starts each topic in `deploy/topics.tsv`. It fails fast if the bot token
is missing (that is why (a)/(b) come first). **Do not re-do the clone/symlink/unit/topic steps
manually** — reference `provision-agent`.

`provision-agent` also symlinks every fleet-common skill from `shared/skills/` into the brain's
`skills/`, and prints them if they are untracked: **commit those symlinks** — they are part of the
brain's declared shape, and leaving them untracked keeps the repo dirty from day one (provisioning
deliberately never commits into an agent's own repo).

The agent is then auto-kept-current by `kb-sync`. Brain **content** (the CLAUDE.md contract,
tools, skills) is authored by the agent (or its designated maintainer), not by the root-agent.

### (d) Commit the roster change provision-agent made

`provision-agent` already appended `<AGENT>` to `infra/fleet-agents` and refreshed the installed
copy — do **not** edit the roster by hand. What remains is the git half: commit and push the infra
repo (the daily divergence check reports a dirty infra clone until you do).

## MANAGE sessions

The wrapper itself — every subcommand, the self-kill guard, rename, rotate, the restart/`--new`
history trap — lives in the shared `topic-management` skill, which every agent loads. Do not restate
it here: two descriptions of one wrapper drift, and this section already had (its command list was
missing `remove`, `urls`, `rotate`, `rotate-all` and `fork`).

What is **privileged-agent-only** is reaching *another* agent's topics. `claude-topic` scopes itself to
the caller's own repo via `kb-agent-*-$(id -un)`, so cross-agent work means becoming that agent:

```bash
# Across the fleet — what the owner usually means by "list them all". (`list --json` never writes; plain
# `list` may commit a name changed in the app.)
for a in $(grep -v '^#' /usr/local/share/agentic/fleet-agents | grep .); do
  echo "=== $a ==="
  sudo -u "$a" -H bash -c 'export XDG_RUNTIME_DIR=/run/user/$(id -u); claude-topic list'
done
```

Mutations (`new`/`remove`/`restart`) run the same way, one agent at a time. Two constraints:

- **`-H` and `XDG_RUNTIME_DIR` are both load-bearing.** Without `-H` the wrapper resolves `$HOME` to
  the privileged agent's and finds the wrong repo — or none; without the runtime dir it cannot reach
  that user's systemd manager. Root without both gets success-shaped emptiness, not an error. The same
  trap catches shell globs: `sudo ls /home/<AGENT>/.config/systemd/user/*.target.wants/` expands the
  glob as *you*, before sudo, so an unreadable directory silently yields no match — which reads as
  "nothing is enabled" when everything is.
- **The wrapper commits `topics.tsv` as that agent**, using that agent's own token — which is exactly
  the `fleet-brain-change` principle, already satisfied. Do not commit into their repo as yourself.

**Archive vs remove.** `remove` keeps the conversation only until Claude Code's own cleanup deletes it
(conversations idle past `cleanupPeriodDays`, default 30). `archive <key>` first copies it to that
agent's `~/.config/agent/archive/<date>-<key>-<sid8>/`, with a `topic.tsv` naming key, name, session
and project folder. **Restoring is yours, by hand** (not rehearsed in the reference deployment): copy
`<sid>.jsonl` (and `<sid>/`) back into `~/.claude/projects/<project>/` if it is gone;
`claude-topic new "<name>"`; stop that unit; set its line in `~/.config/agent/topics.state` to
`<key><TAB><sid>`; `restart <key>`; check with `status <key>` that it resumed `<sid>`.

**Never restart, stop or remove your own currently-running topic from inside itself** — the process
executing the command is the one being killed. Check with
`sed -n 's|.*/claude-topic@\([^/]*\)\.service.*|\1|p' /proc/self/cgroup` first.

## DORMANT — put an agent to sleep without decommissioning it

This, not REMOVE, is what the reference deployment has done, twice. Nothing is deleted, so waking the
agent is cheap; but the fleet needs an explicit way to say "asleep on purpose", because an absence cannot
be told from an accident.

**Keep** the Unix user, the home, linger (the monitor reports an agent it cannot reach), the clones, the bot
account and its token, and **the roster entry in
`fleet-agents`**: without the roster line, a brain is left on disk that no fleet script looks at.

1. **Move the scope first**, and write the decision record: where the work went, and what would wake the
   agent.
2. **Remove its topics**, as that agent: `claude-topic archive <key>`, or `remove <key>` when the
   conversation is not worth keeping. Human-confirm with the owner.
3. **Stop what runs on its own.** First save its last memories: `sudo memory-mirror <AGENT>`, and read the
   result. Then `sudo claude-routine disable <AGENT> <name>` for each routine in
   `/etc/systemd/system/routine-<AGENT>-*.timer` (a dormant agent's routine refuses to run, and fails every
   time), and `sudo systemctl disable --now memory-mirror@<AGENT>.timer`. Its repo is
   about to be archived, so a nightly push would fail and page the owner every night.
4. **Add it to `infra/fleet-dormant`**, commit, push, and run `scripts/install-host-services`
   from your infra clone (the installed copy refuses).
   `--enable-writers` skips the names in that file and `agentic-divergence-check` asserts their timer is
   off. Skip this and a later `--enable-writers` turns the writer back on.
5. **Reduce its allowlist before archiving.** An archived repo is read-only, and `provision-agent` applies
   `deploy/claude-settings.json` exactly as it stands when the agent wakes. Fix that file and push it first.
6. **Mark its `CLAUDE.md` as dormant** and push: title `# <AGENT> — Bootstrap (dormant)`, past tense, what
   happened and how to come back. Keep the untrusted-content rule: the divergence check asserts both, and an
   archived repo cannot be corrected.
7. **Move its live credentials** to whoever took over the work and delete the originals: look in
   `~/.claude.json` (`mcpServers`), `~/.git-credentials` and any secrets file. Moving a secret is a
   human-confirm gate. Take away its bot's write access to repos that are now someone else's; keep the
   grant on its own brain.
8. **Archive the brain repo** on GitHub (the owner: it needs repo admin).
9. Update the shared docs that list the agents: `bootstrap.md` and `shared/policies/github-access-policy.md`.

Do not copy a stdio MCP server (`npx -y <package>`) into the privileged agent's config along with the work.
The runtime starts it at session start, outside the Bash tool, so no allow or deny rule sees it. Leave it
behind, or wrap it so it runs as an unprivileged user.

**Waking it:** un-archive the repo, remove the dormant marker from `CLAUDE.md` and the name from
`fleet-dormant`, check the allowlist, push, run infra's
`scripts/install-host-services` as in step 4, then `provision-agent`, which
turns the memory mirror back on. Check that its bot token has not expired: `provision-agent` stops without it.
Step 2 emptied its topic registry, so create its sessions again, as that agent: `claude-topic new "<Name>"`, or
the archive restore above. Enable its routines again if it had any. Give back only the grants it needs now.

## REMOVE / decommission an agent  ⚠️ DESTRUCTIVE — human-confirm with the owner first

Never run this against the agent whose session you are in: the process doing the teardown is the one being
killed.

```bash
# 1. Stop + disable all its topic services, then linger. Do NOT trust `list-units` alone: it shows only
#    LOADED units, so a stopped topic is missed while its enablement symlink survives. List the symlinks
#    AS that user (in `sudo ls /home/<AGENT>/…*…` your own shell expands the glob, cannot read the
#    directory, and the empty answer reads as "no topics enabled").
sudo -u <AGENT> -H bash --noprofile --norc -c 'export XDG_RUNTIME_DIR=/run/user/$(id -u); for l in ~/.config/systemd/user/*.target.wants/claude-topic@*.service; do [ -L "$l" ] && systemctl --user disable --now "$(basename "$l")"; done; systemctl --user list-units "claude-topic@*" --all --plain --no-legend'
#    the last command must print nothing; disable what it still lists.
sudo loginctl disable-linger <AGENT>
# 2. Remove its routines (root units: stopping its topics does not touch them, and the verb refuses once the
#    agent is off the installed roster), then its nightly memory-mirror timer (a leftover one FAILS nightly
#    after userdel and pages the monitor every cycle until someone notices).
ls /etc/systemd/system/routine-<AGENT>-*.service; sudo ls /var/lib/claude-routines/approved/<AGENT>/
#    for each name in either list (a disabled one has no unit left): sudo claude-routine delete <AGENT> <name>
sudo systemctl disable --now memory-mirror@<AGENT>.timer
# 3. Take it off the roster (and off fleet-dormant if it is there), commit AND push infra.
#    Do not install it yet: install-host-services refuses to drop an agent whose user and brain exist.
sed -i '/^<AGENT>$/d' ~/github/<ORG>/infra/fleet-agents ~/github/<ORG>/infra/fleet-dormant
# 4. Back up the home if anything un-pushed matters, then remove the user. Stopping its services does
#    not reap stray processes: check first.
ps -u <AGENT> -o pid,etime,args
sudo tar czf /root/backup-<AGENT>-$(date +%F).tgz /home/<AGENT>   # holds its tokens: delete it once sure
sudo userdel -r <AGENT>
# 5. Right after: refresh the installed roster, or kb-sync, the monitor and the divergence check keep looking
#    for an agent that no longer exists.
cd ~/github/<ORG>/infra && sudo ./scripts/install-host-services
```

6. GitHub (owner, or a token with org admin): **revoke the bot PAT**, remove the bot as collaborator or
   delete the bot account, and **archive the brain repo**.
7. **Record a decision** documenting the decommission.
8. **Verify:** `sudo agentic-divergence-check` reports nothing about `<AGENT>`.

## Gotchas (learned the hard way)

- **Node is a symlink** → copy the dereferenced real dir (`readlink -f`), else you copy a dangling link
  (`node: command not found` / a `Permission denied` into the source agent's home).
- **Onboarding**: a token/device login skips the onboarding TUI → set `hasCompletedOnboarding` + the
  per-project trust flags in `~/.claude.json`, or the headless topic exits in ~31 ms.
- **First-run `topics.state`**: the topic runner needs to tolerate a missing state file on a brand-new
  agent's first `claude-topic new`; older wrapper copies crash there.
- **cwd matters**: run `git config …` from the agent's `~` — git stats the cwd and fails on directories
  it can't read (e.g. another agent's home).
- **The root-agent can't invite collaborators** (its bot token lacks org admin) — that step is the
  owner's; the root-agent only *accepts* invites via the new bot's token.
- **A fine-grained PAT inherits nothing.** Granting the bot *account* access does not move its
  fine-grained *token*, and neither does an org base permission of `read`. Worse, an empty-selection
  fine-grained token still authenticates and still lists *public* repos, so it looks like it works.
  And one fine-grained token applies a single permission set to every repo it selects, so "brain +
  shared in one token" means **write on the shared governance repo**. Full detail and the definitive
  test are in `shared/policies/github-access-policy.md` §Token type.
- **An empty brain repo provisions "successfully" into a broken agent** — dangling `~/CLAUDE.md`, no
  topics. Seed the brain first; see step (a2).
- **`loginctl enable-linger` is asynchronous.** It returns before the per-user systemd manager and its
  D-Bus socket exist, so a first provisioning can race it: `Failed to connect to bus` and no topics
  enabled. Current `provision-agent` starts `user@<uid>.service` and polls for
  `/run/user/<uid>/bus` before touching topics — if you are running an older copy that prints
  `[ok] topic <key> ()` with an **empty** state, that is this bug, and the topic is not running.

## Validation

- `claude-topic list` (as the agent) shows every topic `active` **with a non-empty sessionId** — an
  empty sessionId column means the session never registered, usually the unauthenticated-first-start
  case above.
- `git -C <a-repo> push --dry-run` works as the bot.
- The agent opens in the Claude web / mobile app.
- Re-running `ORG=<ORG> provision-agent <AGENT> <BRAIN>` reports only `[skip]`/`[ok]`, exits 0, and does
  not disturb the running session.
- `sudo agentic-divergence-check` is clean — it verifies `~/CLAUDE.md` resolves and that every file the
  bootstrap names exists, which catches a half-seeded brain.
