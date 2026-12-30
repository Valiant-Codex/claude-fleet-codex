# infra — the host layer

This is the **host layer** template: everything that needs root on the VPS and is shared by every
agent. It is one of the repos your root agent creates in your GitHub org (`<ORG>/infra`) from this
template. Nothing here contains a secret — real secrets live on the box, out of git (see
the Claude Fleet Codex docs (`secrets.md`)).

## What's in here

| Path | What it is |
|---|---|
| `bin/claude-topic` | The control surface for an agent's Remote-Control sessions. Installed **root-owned** at `/usr/local/bin/claude-topic`; drives the systemd units below. See the Claude Fleet Codex docs (`runtime.md`). |
| `bin/claude-topic-session-hook` | SessionStart hook, installed **root-owned**: records the sessionId the runtime mints on startup/resume/`/clear`/compaction into `topics.state`, so the next restart resumes the right conversation. Registered per agent in `deploy/claude-settings.json`. |
| `bin/claude-routine` | Scheduled headless Claude Code routines, one per agent (`routines/<name>.md` in the agent's brain). Installed **root-owned** by `install-host-services`, with its state under `/var/lib/claude-routines`; installing it schedules nothing. A routine runs only in the exact version the owner approved (`sudo claude-routine show … --json`, then `approve <agent> <name> <sha256>`, then `enable`) — the approval flow is in the script's header, and needs no dashboard. Requires `python3-yaml`. A failed run is a failed `routine-<agent>-<name>.service`, which `agentic-monitor` reports. |
| `systemd/claude-topic@.service` | Per-agent **user** unit that supervises one `claude --remote-control` session (survives crash + reboot, no tmux). |
| `systemd/kb-sync.{service,timer}` | Host timer that fast-forwards every agent's git clones every 15 min (Tier-2: inert data only). A pull that hangs is stopped after 120 s (`KB_SYNC_PULL_TIMEOUT`) and the other repos still sync; a run past ten minutes becomes a failed unit. |
| `systemd/agentic-monitor.{service,timer,env.example}` | Host timer (~5 min) — health check + dead-man's-switch heartbeat to healthchecks.io. See the Claude Fleet Codex docs (`monitoring.md`). |
| `fleet-dormant` | Agents that are deliberately asleep. Read by `install-host-services --enable-writers` (skips them), `agentic-divergence-check` (inverts its timer assertion), `claude-topic rotate-all --agent` (refuses) and `claude-routine` (their routines do not run). Empty means none. |
| `systemd/agentic-divergence-check.{service,timer}` | Daily structural drift check + OS/Dokploy update report, alarmed via its own healthchecks.io ping. See the Claude Fleet Codex docs (`divergence-check.md`). |
| `systemd/memory-mirror@.{service,timer}` | Per-agent nightly mirror of the runtime's auto-memory into the brain repo (an unattended writer — enabled per agent by `provision-agent`, with disclosure). |
| `scripts/install-host-services` | Installs **and enables** the host timers above, and derives `installed.manifest` from what it installs. Run once per box. |
| `scripts/provision-agent` | Tier-3: brings one agent fully up from git + its restored secret (incl. roster registration + its memory-mirror timer). The single bring-up / recovery path. |
| `scripts/kb-sync`, `scripts/agentic-monitor`, `scripts/agentic-divergence-check`, `scripts/memory-mirror` | The scripts the timers run. |
| `scripts/codex-review`, `scripts/codex-update`, `scripts/codex/`, `systemd/codex-{remote,update}.*` | **Optional.** OpenAI's Codex as the second reviewer of plans, run as the unprivileged Unix user `codex`: the command the agents call, the daily updater, Codex's instructions, configuration and sudo rule. Installed only where that user exists, and turned on by the owner. Set-up and risks: the Claude Fleet Codex docs (`second-model-review.md`). |
| `scripts/failopen-lint` | Mechanical fail-open lint for the shell scripts here: flags `\|\| true`, `2>/dev/null` feeding a result and loops over a variable unless a nearby comment says why empty is clean. `python3 scripts/failopen-lint <script>`; it reports, it does not gate. |
| `fleet-agents` | The fleet roster — single source of truth for which agents the host scripts cover; maintained by `provision-agent`. |
| `tests/*.test.sh` | Fixture tests: `memory-mirror` (reachability and count across topic folders and `archive/`; the secret scan, the scanned private copy and the one-run lock), `claude-topic-session-hook` (the `/clear` case), `claude-topic` (`new`/`key-for` name-derived keys and `list --json` `app_name`, `rename`, `archive`, the leftover-process report of `stop`/`remove`, the network wait, and `list --json` reading the transcripts once), `claude-routine` (definition validation, approve/exec/judging, units, and the 2026-11-26 security-pass cases), `agentic-monitor` (what it pings and when), `agentic-divergence-check` (the daily report's one-message-per-new-finding rule and the work-file pass), `kb-sync` (a hung pull), `codex-review` (what is sent, and that no answer never reads as one) and `codex-update` (which version it takes, and what leaves the current one in place), and `install-host-services` (step 0 stops on any uncommitted file it installs). Each failing case is shown to fire. Run with `bash tests/<name>.test.sh`; exit 0 = all pass. Needs `git`, `jq`, `python3-yaml` and `systemd-analyze`; no root. |

## Bring-up order (on a fresh box)

```bash
# 1) host services (once)
sudo ./scripts/install-host-services
#    then set the two secret ping URLs, HC_URL and UPDATE_HC_URL (two separate healthchecks.io checks):
#    sudo nano /etc/agentic-monitor.env   (mode 600)

# 2) per agent (once each) — ORG is your GitHub org that owns the repos
ORG=<your-github-org> ./scripts/provision-agent <unix-user> <brain-repo>
```

`provision-agent` is **idempotent** — re-run it any time to converge a box back to the git state.
Both scripts self-elevate (`sudo`) as needed.

## Placeholders to replace

`<ORG>` — your GitHub org, passed to `provision-agent` as an environment variable for cloning.
Agents and their repos are discovered on disk at runtime (`~/github/<org>/kb-agent-<role>-<name>`),
so the scripts themselves need no editing; the literal `<ORG>` strings are in comments only. The one exception is
`scripts/codex/AGENTS.md`, Codex's instructions: fill in `<ORG>` and `<OWNER>` there if you use it.

## Why root-owned wrapper + explicit provisioning

The wrapper is the one thing every agent *executes*, so it is installed root-owned and is **only**
ever written by an explicit Tier-3 step (`provision-agent` or `install-host-services`) — never by
the 15-minute auto-sync. That
split (git = portable source of truth; provisioning = apply + security boundary; kb-sync = refresh
inert data only) is the core of the model. Read the Claude Fleet Codex docs (`config-model.md`).
