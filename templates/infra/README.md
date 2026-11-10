# infra — the host layer

This is the **host layer** template: everything that needs root on the VPS and is shared by every
agent. It is one of the repos your root agent creates in your GitHub org (`<ORG>/infra`) from this
template. Nothing here contains a secret — real secrets live on the box, out of git (see
the Claude Fleet Codex docs (`secrets.md`)).

## What's in here

| Path | What it is |
|---|---|
| `bin/claude-topic` | The control surface for an agent's Remote-Control sessions. Installed **root-owned** at `/usr/local/bin/claude-topic`; drives the systemd units below. See the Claude Fleet Codex docs (`runtime.md`). |
| `systemd/claude-topic@.service` | Per-agent **user** unit that supervises one `claude --remote-control` session (survives crash + reboot, no tmux). |
| `systemd/kb-sync.{service,timer}` | Host timer that fast-forwards every agent's git clones every 15 min (Tier-2: inert data only). |
| `systemd/agentic-monitor.{service,timer,env.example}` | Host timer (~5 min) — health check + dead-man's-switch heartbeat to healthchecks.io. See the Claude Fleet Codex docs (`monitoring.md`). |
| `fleet-dormant` | Agents that are deliberately asleep. Read by both `install-host-services --enable-writers` (skips them) and `agentic-divergence-check` (inverts its timer assertion). Empty means none. |
| `systemd/agentic-divergence-check.{service,timer}` | Daily structural drift check + OS/Dokploy update report, alarmed via its own healthchecks.io ping. See the Claude Fleet Codex docs (`divergence-check.md`). |
| `systemd/memory-mirror@.{service,timer}` | Per-agent nightly mirror of the runtime's auto-memory into the brain repo (an unattended writer — enabled per agent by `provision-agent`, with disclosure). |
| `scripts/install-host-services` | Installs **and enables** the host timers above, and derives `installed.manifest` from what it installs. Run once per box. |
| `scripts/provision-agent` | Tier-3: brings one agent fully up from git + its restored secret (incl. roster registration + its memory-mirror timer). The single bring-up / recovery path. |
| `scripts/kb-sync`, `scripts/agentic-monitor`, `scripts/agentic-divergence-check`, `scripts/memory-mirror` | The scripts the timers run. |
| `fleet-agents` | The fleet roster — single source of truth for which agents the host scripts cover; maintained by `provision-agent`. |
| `tests/*.test.sh` | Fixture tests for `memory-mirror` (reachability and count across topic folders and `archive/`) and `claude-topic-session-hook` (the `/clear` case). Each failing case is shown to fire. Run with `bash tests/<name>.test.sh`; exit 0 = all pass. |

## Bring-up order (on a fresh box)

```bash
# 1) host services (once)
sudo ./scripts/install-host-services
#    then set the real HC_URL secret:  sudo nano /etc/agentic-monitor.env   (mode 600)

# 2) per agent (once each) — ORG is your GitHub org that owns the repos
ORG=<your-github-org> ./scripts/provision-agent <unix-user> <brain-repo>
```

`provision-agent` is **idempotent** — re-run it any time to converge a box back to the git state.
Both scripts self-elevate (`sudo`) as needed.

## Placeholders to replace

`<ORG>` — your GitHub org, passed to `provision-agent` as an environment variable for cloning.
Agents and their repos are discovered on disk at runtime (`~/github/<org>/kb-agent-<role>-<name>`),
so the scripts themselves need no editing; the literal `<ORG>` strings are in comments only.

## Why root-owned wrapper + explicit provisioning

The wrapper is the one thing every agent *executes*, so it is installed root-owned and is **only**
ever written by the explicit Tier-3 `provision-agent` step — never by the 15-minute auto-sync. That
split (git = portable source of truth; provisioning = apply + security boundary; kb-sync = refresh
inert data only) is the core of the model. Read the Claude Fleet Codex docs (`config-model.md`).
