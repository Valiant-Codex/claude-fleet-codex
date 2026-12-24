<!-- title: Monitoring — a dead-man's switch, because silence is the alarm -->
# Monitoring

One small, robust monitoring component — a host-level health check that heartbeats an **external**
dead-man's switch. The design principle: **silence is the alarm.** If the box, Docker, the network, or
the monitor itself dies, you still get told, because the *absence* of a heartbeat is what triggers the
alert.

## What runs

**`agentic-monitor`** runs on the host (OUTSIDE Docker, so it survives a Docker/Dokploy failure), every
~5 minutes via a systemd timer. Each run does a few binary local checks, then pings
[healthchecks.io](https://healthchecks.io):

- all ok → ping `<HC_URL>` (heartbeat)
- problem, 1st cycle → ping `<HC_URL>` with a "pending" body (no alarm yet — hysteresis)
- problem, 2nd consecutive cycle → ping `<HC_URL>`, then `<HC_URL>/fail` with the detail →
  healthchecks alerts you
- the same problems again → one quiet `/fail` per cycle (already told: no new message)
- **a new problem while already red** → a success (`changed: …`) and then the `/fail`, so you are told
  (see below)
- **urgent** problem → `/fail` on **first** detection, no hysteresis (see below)
- script/timer/box/network dead → no ping at all → healthchecks alerts on the missed heartbeat

Checks include: Docker daemon up and no unhealthy/restarting containers; **critical containers present**
(catches an exited/vanished reverse proxy) and **HTTP liveness** (catches "up but broken"); disk usage;
available memory; failed **system** units; failed **per-agent user units** (an agent's own MCP-server
service can fail where nothing else looks); `kb-sync` freshness; a missing/empty fleet roster; and
**every agent's topic sessions active**.

`MONITOR_EXPECT_CONTAINERS` is declarative on purpose — no code can infer whether an absent container
is intentional. Own its maintenance in your deploy procedure: **add a name substring when you deploy
a production service, remove it when you tear one down** (a stale entry alarms forever, which teaches
you to ignore the monitor).

Four properties keep it trustworthy:
- **Hysteresis** — most problems must persist **2 cycles** before a `/fail`, so a single blip doesn't
  page you. The exception is **memory exhaustion**, which alarms on **first** detection
  (`MONITOR_MEM_MIN_PCT`): hysteresis assumes the second cycle will still run, and a box deep into
  swap may not get there — the check that waits politely is the one that never fires.
- **Fail-safe** — the alert path lives *off* the box (healthchecks.io → Telegram/your channel), so it
  works precisely when the box doesn't.
- **One message for each new problem, no repeats** (0.15.0). healthchecks.io notifies only when a check
  *changes* state, so a second problem on a check already red used to reach nobody. The state file now
  keeps the problem names seen last cycle and those already told, without the figures that move by
  themselves (disk %, minutes): `disk:95%` → `disk:96%` is the same problem, a second failed unit is a
  new one. A confirmed name not told yet sends a success and then the `/fail`, so your channel shows an
  "up" just before the new "down". A new problem whose pings were not delivered is sent again next
  cycle. A fault that changes name every cycle (a crash loop) is alarmed once at its third cycle in a
  row.
- **It says when it could not look.** Each per-agent check ends with a marker; when a check run as an
  agent does not reach its end (a removed user, PAM, a roster typo), the agent is reported as
  `agent-check-failed[<agent>]` instead of reading as "every topic active" (0.15.0).

And one property it does **not** have. "Every agent's topic sessions active" means the systemd units
are running — it does **not** mean the Remote Control bridges are reachable. That failure is
server-side and invisible from the box, so no monitor can catch it. Topics resume at boot and normally
reconnect; after a reboot open the apps, and `claude-topic fork` any topic that answers "session can't be
found". See [`runtime.md`](runtime.md), "`active` is not
`reachable`".

## Setup (done during bring-up)

1. `sudo ./scripts/install-host-services` installs the `agentic-monitor` timer (plus `kb-sync` and the
   daily update section of `agentic-divergence-check`).
2. Create a check on healthchecks.io — **period ~5 min, grace ~20 min** — and connect it to **Telegram**
   (or email/Slack/etc.).
3. Put its ping URL into `/etc/agentic-monitor.env` (mode 600, **not in Git**) as `HC_URL`.
   Add a second check as `UPDATE_HC_URL` for the daily divergence + update report. It is required: without it that
   check exits 2, its unit fails, and this monitor reports it. It feeds the
   [patch-management skill](../templates/root-agent-skills/patch-management/SKILL.md) (security auto,
   feature bumps deliberate).

```ini
# /etc/agentic-monitor.env   (mode 600 — the ping URL is a capability, keep it secret)
HC_URL=<HC_URL>
DISK_MAX=90
MONITOR_EXPECT_CONTAINERS="traefik dokploy"     # if you run Dokploy
MONITOR_HTTP_CHECKS="traefik=http://localhost:80 dokploy=http://localhost:3000"     # if you run Dokploy
```

## Operating it

- **Test detection, no ping:** `sudo agentic-monitor --dry-run` (it leaves the alarm state alone too).
- **Fixture tests:** `bash tests/agentic-monitor.test.sh` in `infra`, with stubs for every tool that
  reads the host and for curl.
- **Test the alert chain** without putting `HC_URL` (a capability URL) on a command line:
  `sudo bash -c 'u=$(sed -n "s/^HC_URL=//p" /etc/agentic-monitor.env) && curl -fsS --data-raw test "$u/fail" >/dev/null && curl -fsS "$u" >/dev/null && echo sent'`.
  `--dry-run` prints `<HC_URL>`, never the URL (0.13.0; before that it printed it in full).
- **When it fires:** read the Telegram body — on a `/fail` it names what broke
  (`containers:…`, `disk:92%`, `topics-down[<agent>]:…`, `user-units[<agent>]:…`, `agent-check-failed[<agent>]`, `kb-sync:stale(50m)`, `failed-units:…`). A
  **missed heartbeat** (no body) means the box/Docker/network/monitor is down — inspect the host
  directly.
- **Silence known noise:** add substrings to `MONITOR_EXCLUDE_CONTAINERS` / `MONITOR_EXCLUDE_UNITS` so a
  real problem stands out. Keep excludes few and documented.

## Portability

The monitor is part of the `infra` repo, so a new box gets it from `install-host-services`; only the
secret `HC_URL` is restored out-of-band. Same story as everything else here — the config is in Git, the
secret isn't.

## Deliberately not covered

- **Backup restore-tests** — a good second check to add (a healthchecks.io check that a backup job
  actually ran), but out of scope for the base template.
- **App deploy events** — Dokploy's own notifications can cover these; they run in Docker, so they're
  not on the critical alarm path (which must survive Docker being down).
