#!/usr/bin/env bash
# Fixture tests for claude-routine enable / disable / run-now and the units they write.
# Oracle: the contract is the header of bin/claude-routine; REQ-n labels are requirement ids from the
# reference deployment's spec, kept as case labels (REQ-1, REQ-4 here). systemctl is faked at the
# process boundary (it logs its argv). Each refusal sits beside an acceptance.
set -uo pipefail
verb="$(cd "$(dirname "$0")/.." && pwd)/bin/claude-routine"
t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT
me="$(id -un)"
fail=0
ok()  { echo "ok   $1"; }
bad() { echo "FAIL $1"; fail=1; }
check() { if eval "$2"; then ok "$1"; else bad "$1 ($3)"; fi; }

cat > "$t/fake-systemctl" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$FAKE_LOG"
if [ "$1" = show ]; then echo "Thu 2026-11-26 20:30:00 CET"; fi
# systemd answers "not loaded" and exits 1 when there is nothing to reset
if [ "$1" = reset-failed ]; then echo "Failed to reset failed state of unit $2: Unit $2 not loaded." >&2; exit 1; fi
exit 0
EOF
chmod +x "$t/fake-systemctl"
repo() { echo "$t/home/$me/github/acme-labs/kb-agent-ops-$me/routines"; }
setup() {
  rm -rf "$t/home" "$t/state" "$t/units" "$t/log"; mkdir -p "$(repo)" "$t/state" "$t/units"; : > "$t/log"
  printf '%s\n' "$me" > "$t/roster"; : > "$t/dormant"
  cat > "$(repo)/evening.md" <<'EOF'
---
type: routine
title: Evening probe
description: A fixture routine.
schedule: "*-*-* 20:30:00 UTC"
model: claude-haiku-5-5
tools: []
mcp_tools: [mcp__workspace-mcp__list_tasks]
max_turns: 10
max_budget_usd: 0.5
timeout_minutes: 15
---
Sync the tasks.
EOF
}
R() { CR_HOME_ROOT="$t/home" CR_STATE="${STATE_OVERRIDE:-$t/state}" CR_ROSTER="$t/roster" CR_DORMANT="$t/dormant" \
      CR_UNIT_DIR="$t/units" CR_SYSTEMCTL="$t/fake-systemctl" FAKE_LOG="$t/log" "$verb" "$@"; }
sha() { sha256sum "$(repo)/evening.md" | cut -d' ' -f1; }
approve() { R approve "$me" evening "$(sha)" >/dev/null 2>&1; }
svc="$t/units/routine-$me-evening.service"; tmr="$t/units/routine-$me-evening.timer"
st() { R list --json | jq -r '.agents[0].routines[0].state'; }

# --- enable refuses anything not approved in its current version --------------------------------
setup
check "REQ-4 enable refuses a draft"            '! R enable "$me" evening >/dev/null 2>&1 && [ ! -e "$tmr" ]' "enabled"
approve; echo "edit" >> "$(repo)/evening.md"
check "REQ-4 enable refuses a changed routine"  '! R enable "$me" evening >/dev/null 2>&1 && [ ! -e "$tmr" ]' "enabled"
setup; approve; echo "$me" > "$t/dormant"
check "REQ-4 enable refuses a dormant agent"    '! R enable "$me" evening >/dev/null 2>&1 && [ ! -e "$tmr" ]' "enabled"
setup; approve
check "REQ-1 enable is root-only (state dir owner)" '! STATE_OVERRIDE=/usr/share R enable "$me" evening >/dev/null 2>&1 && [ ! -e "$tmr" ]' "enabled"

# --- enable writes the two units and starts the timer ---------------------------------------------
setup; approve
check "REQ-4 enable of an approved routine succeeds" 'R enable "$me" evening >/dev/null' "refused"
check "REQ-4 service runs as the agent"         'grep -qx "User=$me" "$svc"' "$(cat "$svc")"
check "REQ-4 service is oneshot"                'grep -qx "Type=oneshot" "$svc"' "$(cat "$svc")"
check "REQ-4 service runs exec for this routine" 'grep -qx "ExecStart=/usr/local/bin/claude-routine exec $me evening" "$svc"' "$(cat "$svc")"
check "REQ-4 service timeout covers the run"     'grep -qx "TimeoutStartSec=18min" "$svc"' "$(cat "$svc")"
check "REQ-4 service has no new privileges"      'grep -qx "NoNewPrivileges=yes" "$svc"' "$(cat "$svc")"
check "REQ-4 timer carries the schedule"         'grep -qx "OnCalendar=\*-\*-\* 20:30:00 UTC" "$tmr"' "$(cat "$tmr")"
check "REQ-4 timer is persistent"                'grep -qx "Persistent=true" "$tmr"' "$(cat "$tmr")"
check "REQ-4 daemon-reload then enable --now the timer" 'grep -qx "daemon-reload" "$t/log" && grep -qx "enable --now routine-$me-evening.timer" "$t/log"' "$(cat "$t/log")"
check "REQ-4 run and work dirs exist, private"   '[ "$(stat -c %a "$t/state/runs/$me")" = 700 ] && [ "$(stat -c %a "$t/state/work/$me")" = 700 ]' "$(ls -la "$t/state")"
check "REQ-1 list shows enabled with next run"   "R list --json | jq -e '.agents[0].routines[0].state==\"enabled\" and .agents[0].routines[0].next_run!=null' >/dev/null" "$(R list --json)"

# --- approving a new version of an enabled routine rewrites its timer -----------------------------
sed -i 's/^schedule: .*/schedule: "*-*-* 21:15:00 UTC"/' "$(repo)/evening.md"; : > "$t/log"
check "REQ-4 an edit leaves the timer installed but the state changed" '[ -e "$tmr" ] && [ "$(st)" = changed ]' "$(st)"
approve
check "REQ-4 approve of an enabled routine rewrites the schedule" 'grep -qx "OnCalendar=\*-\*-\* 21:15:00 UTC" "$tmr"' "$(cat "$tmr")"
check "REQ-4 ... and reloads and restarts the timer"  'grep -qx "daemon-reload" "$t/log" && grep -qx "restart routine-$me-evening.timer" "$t/log"' "$(cat "$t/log")"

# --- disable -------------------------------------------------------------------------------------
: > "$t/log"
check "REQ-4 disable succeeds"                  'R disable "$me" evening >/dev/null' "refused"
check "REQ-4 disable stops the timer first"     '[ "$(head -1 "$t/log")" = "disable --now routine-$me-evening.timer" ]' "$(cat "$t/log")"
check "REQ-4 disable removes both units"        '[ ! -e "$tmr" ] && [ ! -e "$svc" ]' "$(ls "$t/units")"
check "REQ-4 disabled routine is approved again" '[ "$(st)" = approved ]' "$(st)"
check "REQ-4 disable of a routine that is not enabled is a no-op success" 'R disable "$me" evening >/dev/null' "refused"

# A failed run leaves the service listed as failed after its file is gone, and the host monitor reports it
# every 5 minutes. The reset comes last: before the file is gone and reloaded, systemd could keep it.
cleared='[ "$(tail -1 "$t/log")" = "reset-failed routine-$me-evening.service" ]'
setup; approve; R enable "$me" evening >/dev/null; : > "$t/log"
check "REQ-4 disable clears a failed run, and a run that did not fail is no error" 'R disable "$me" evening >/dev/null 2>&1 && eval "$cleared"' "$(cat "$t/log")"
setup; approve; R run-now "$me" evening >/dev/null; : > "$t/log"
check "REQ-4 ... also of a routine only ever run by hand" 'R disable "$me" evening >/dev/null 2>&1 && eval "$cleared"' "$(cat "$t/log")"
setup; approve; R enable "$me" evening >/dev/null; : > "$t/log"
check "REQ-12 delete clears a failed run too"   'R delete "$me" evening >/dev/null 2>&1 && eval "$cleared"' "$(cat "$t/log")"

# --- run-now -----------------------------------------------------------------------------------
setup
check "REQ-13 run-now refuses a draft"          '! R run-now "$me" evening >/dev/null 2>&1 && ! grep -q start "$t/log"' "$(cat "$t/log")"
approve; : > "$t/log"
check "REQ-13 run-now of an approved routine succeeds" 'R run-now "$me" evening >/dev/null' "refused"
check "REQ-13 run-now installs the service but no timer" '[ -e "$svc" ] && [ ! -e "$tmr" ]' "$(ls "$t/units")"
check "REQ-13 run-now starts it without waiting" 'grep -qx "start --no-block routine-$me-evening.service" "$t/log"' "$(cat "$t/log")"
check "REQ-13 run-now does not enable anything" '! grep -q "^enable" "$t/log"' "$(cat "$t/log")"
check "REQ-4 a service without a timer is not 'enabled'" '[ "$(st)" = approved ]' "$(st)"

# --- names never reach a unit file unvalidated -----------------------------------------------------
setup; approve
check "enable refuses a path-like name"         '! R enable "$me" "../x" >/dev/null 2>&1 && [ -z "$(ls "$t/units")" ]' "$(ls "$t/units")"

# --- new (REQ-12): a valid draft template, written as the agent, never over an existing file -----
setup; rm -rf "$(repo)"
check "REQ-12 new creates routines/<name>.md"   'R new "$me" fresh >/dev/null && [ -f "$(repo)/fresh.md" ]' "$(ls "$(repo)" 2>&1)"
check "REQ-12 the template is a valid draft"     '[ "$(R list --json | jq -r ".agents[0].routines[]|select(.name==\"fresh\")|.state")" = draft ]' "$(R list --json)"
check "REQ-12 new never overwrites"              '! R new "$me" fresh >/dev/null 2>&1' "overwrote"
check "REQ-12 new refuses a bad name"            '! R new "$me" "Bad Name" >/dev/null 2>&1' "accepted"
check "REQ-12 new runs only as the agent"        '! R new fixture-nobody fresh2 >/dev/null 2>&1' "accepted"

# --- delete: units, approval and runs go; the definition file is git's business ---------------
setup; approve; R enable "$me" evening >/dev/null; mkdir -p "$t/state/runs/$me/evening"; touch "$t/state/runs/$me/evening/x.json"; : > "$t/log"
check "delete is root-only"                     '! STATE_OVERRIDE=/usr/share R delete "$me" evening >/dev/null 2>&1 && [ -e "$tmr" ]' "deleted"
check "delete succeeds"                         'R delete "$me" evening >/dev/null' "refused"
check "delete stops the timer and removes both units" 'grep -qx "disable --now routine-$me-evening.timer" "$t/log" && [ ! -e "$tmr" ] && [ ! -e "$svc" ]' "$(cat "$t/log"; ls "$t/units")"
check "delete removes the approval copy"        '[ ! -e "$t/state/approved/$me/evening.md" ]' "still there"
check "delete removes the runs"                 '[ ! -e "$t/state/runs/$me/evening" ]' "still there"
check "delete leaves the definition file alone" '[ -f "$(repo)/evening.md" ]' "gone"
setup; approve; rm "$(repo)/evening.md"
check "delete works when the file is already gone" 'R delete "$me" evening >/dev/null && [ ! -e "$t/state/approved/$me/evening.md" ]' "refused"
setup; mkdir -p "$t/keep" "$t/state/runs/$me"; touch "$t/keep/precious"; ln -s "$t/keep" "$t/state/runs/$me/evening"
check "delete removes a symlinked runs dir as a link, never its target" 'R delete "$me" evening >/dev/null && [ ! -L "$t/state/runs/$me/evening" ] && [ -e "$t/keep/precious" ]' "$(ls -la "$t/keep" "$t/state/runs/$me" 2>&1)"
check "delete refuses a path-like name"         '! R delete "$me" "../x" >/dev/null 2>&1' "accepted"

[ "$fail" = 0 ] && echo "ALL OK" || echo "SOME FAILED"
exit "$fail"
