<!-- title: The Config Model — portability and security in one boundary -->
# The Config Model

This is the idea that makes the whole system portable *and* safe at the same time. Read it before you
change how anything is wired.

## The problem it solves

You want agents to be **portable between machines**: move to another VPS, or recover a broken one,
and get every brain and its configuration back with minimal effort — *clone and run*, not *rebuild
from scratch*. The obvious way to get there is to put everything in Git and auto-sync it into
the live locations on a short timer.

The trap: if one low-trust, unreviewed, auto-applied channel (git → 15-min sync → live location)
carries **everything**, it ends up carrying three payloads with very different trust levels:

| Payload | Trust | Safe to auto-apply? |
|---|---|---|
| Inert data (governance markdown, brain content) | low-risk | ✅ yes |
| **Executables** (the session wrapper, scripts) | high-risk | ❌ no |
| **Permission grants** (tool allowlists) | high-risk | ❌ no |

Auto-applying the last two turns your shared repo into a **root-execution channel** and your committed
allowlist into a **silent permission grant** — a hostile or mistaken commit reaches a live, executing
state with no review. Portability and security *look* opposed only because one mechanism is doing all
three jobs. Separate them and the tension disappears.

## The three tiers

### Tier 1 — Git is the portable source of truth
*Everything* portable lives in Git: agent brains (identity, memory, skills, tools), shared governance,
the `claude-topic` wrapper and systemd unit (in `infra`), a **curated** per-agent settings/allowlist
(`deploy/claude-settings.json` in each brain), and the provisioning script itself. Moving VPS loses
nothing. Secrets are the **only** exception — they never go in Git (see [`secrets.md`](secrets.md)).

### Tier 2 — `kb-sync` auto-refresh (every 15 min, no review)
A timer fast-forwards each repo. It refreshes **only inert data**. It must **never** be the thing that
installs an executable or grants a permission. Low-trust channel ⇒ low-risk payload only. Fail-safe: on
a non-fast-forward, or an uncommitted edit to a file origin also changed, it logs `skip` and moves on — never forces, never merges. A linked
worktree (`.git` is a file) is skipped too: it is one session's working copy, and pulling it would move
the base of a task in progress.

### Tier 3 — `provision-agent` (explicit, run by the privileged agent, reviewable)
The step that installs executables (to root-owned `/usr/local/bin`, together with the host-wide
`install-host-services`), writes the agent's systemd units, materializes live settings as **real
installed copies** (not live symlinks into the auto-synced repo), enables linger, and starts sessions.
It expects secrets to have been restored out-of-band and fails fast if they're missing.

**One exception: routines.** `claude-routine enable` and `run-now` (root-only; `approve` too, for an
enabled routine) write `routine-<agent>-<name>.service`, and `enable` its `.timer`, into
`/etc/systemd/system`, outside any provisioning run. What they schedule is still gated: the unit runs only bytes that match a root-owned copy root
made with `approve`, so a definition that arrives by git — Tier 2 — is data and never runs unapproved.
The review point moves from re-provisioning to approval. Without a console in front of it, approval
is whoever has root; an enabled routine is an unattended writer, so treat `enable` as a human-confirm
step. See [`runtime.md`](runtime.md#routines).

It is simultaneously:
- the **portability mechanism** — a new box is `install-host-services` once, then `provision-agent <user> <brain>` per agent;
- the **security boundary** — a hostile or mistaken git commit cannot reach a live/executing state
  without a deliberate re-provision.

```
   Tier 1: GIT  ──────────────►  Tier 2: kb-sync (15m)  ──►  live inert data (brains, governance)
   (portable truth)     │                                     [safe to auto-apply]
                        │
                        └──────►  Tier 3: provision-agent  ──►  executables, systemd units, settings
                                  (explicit, reviewed)          [the review point + security boundary]
```

## What this buys you

- **The auto-loop's payload matches its trust.** `kb-sync` stays the dumb, frequent, unreviewed
  refresher it is — but only for data that's safe to apply blindly.
- **Portability is fully preserved.** Nothing leaves Git; the curated settings and the provisioning
  logic are versioned. A new box is reproducible from the repos + the restored secret.
- **Uses Claude Code's own two-file split correctly.** `deploy/claude-settings.json` (curated,
  intentional, portable) is installed as `~/.claude/settings.json`; `~/.claude/settings.local.json`
  (auto-accumulated per-session approvals — host-specific, security-sensitive noise) stays local,
  git-ignored, and is **never** carried.

## Consequences you should expect

- **Live settings changes no longer auto-propagate.** Changing a permission means editing
  `deploy/claude-settings.json` and re-provisioning, not a 15-minute pull. That's the intended review
  point, not a regression.
- **The wrapper is root-owned and only written by Tier-3.** The one thing every agent *executes* is
  installed by root and never touched by the auto-sync.
- **Moving VPS** = restore the agents' secrets, clone `infra` and run `install-host-services` once, then
  `ORG=<ORG> provision-agent <user> <brain>` per agent.
  **Changing harness** is not something this framework supports: the wrapper, the unit, the settings
  file, skills discovery, the memory store and the brain files themselves are Claude Code's. What you
  would carry to another harness is the model — Git as source of truth, one provisioning boundary, a
  shared governance repo — rebuilt, not copied ([`portability.md`](portability.md)).

## What lives where (quick reference)

| Concern | Versioned in Git | Applied to the box by |
|---|---|---|
| Identity / memory / skills / tools | brain repo | kb-sync (inert) |
| Shared governance | `kb-agent-shared` | kb-sync (inert) |
| Curated settings / allowlist | `deploy/claude-settings.json` | **provision-agent** (real copy) |
| Session wrapper + systemd unit | `infra` | **provision-agent** (wrapper root-owned; the unit is a real copy in the agent's home, compared with `infra` every day) |
| Routine definitions (optional) | `routines/` in the brain repo | kb-sync (inert); run only after root's `claude-routine approve`, scheduled by `enable` |
| Work files (plan and state of larger or suspended work) | `work/` in the brain repo | kb-sync (inert); read daily by the divergence check as the agent, never executed |
| Secrets (tokens/keys) | **never** | restored out-of-band ([`secrets.md`](secrets.md)) |
| Per-session auto-approvals, session IDs, account state | **never** | volatile, stays on the box |
| Routine approvals and run records | **never** | root-owned under `/var/lib/claude-routines`; a new box approves again |
