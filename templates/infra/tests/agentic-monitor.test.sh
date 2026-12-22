#!/usr/bin/env bash
# Fixture tests for scripts/agentic-monitor: what it pings, and when. Run as any user:
#   tests/agentic-monitor.test.sh
# The real script runs, from a copy whose config, state and backup-marker paths point into a temp
# folder, with every tool that reads the host or the network replaced by a stub placed first on PATH.
# The curl stub records the pings (never sends them) and lets through only calls to 127.0.0.1.
set -uo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
t="$(mktemp -d)"; web=""; trap '[ -n "$web" ] && kill "$web" 2>/dev/null; rm -rf "$t"' EXIT
fail=0
expect(){ if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1"; printf '     expected: %s\n     got:      %s\n' "${2//$'\n'/ // }" "${3//$'\n'/ // }"; fail=1; fi; }

sed -e "s#^CONF=.*#CONF=$t/conf#" -e "s#^STATE=.*#STATE=$t/state#" -e "s#/var/lib/ops-backup/#$t/ops-backup/#g" \
  "$here/scripts/agentic-monitor" > "$t/monitor"; chmod +x "$t/monitor"
# Nothing below may touch the live monitor's files: stop if the copy still names one outside a comment.
if grep -vE '^\s*#' "$t/monitor" | grep -qE '/run/agentic-monitor|/etc/agentic-monitor|/var/lib/ops-backup'; then
  echo "FAIL the copy under test still points at the host's own files"; exit 1; fi

mkdir -p "$t/bin" "$t/home/github/acme-labs/kb-agent-x-$(id -un)/deploy"
printf 'one\tOne\n' > "$t/home/github/acme-labs/kb-agent-x-$(id -un)/deploy/topics.tsv"
echo "fakeagent" > "$t/roster"
stub(){ cat > "$t/bin/$1"; chmod +x "$t/bin/$1"; }
# Each stub answers from a file in $t, so a case changes the world by writing one.
stub docker <<'S'
#!/bin/sh
case "$*" in
  info) exit 0 ;;
  *Status*) while read -r n; do echo "$n Up 2 minutes (unhealthy)"; done < "$T/unhealthy" ;;
  *) echo "n8n-1" ;;
esac
S
stub systemctl <<'S'
#!/bin/sh
case "$*" in
  "--user show-environment") exit 0 ;;
  "--user is-enabled"*) exit 0 ;;
  "--user is-active"*) [ ! -e "$T/topic-down" ] ;;
  "--user list-units"*) while read -r n; do echo "$n loaded failed failed x"; done < "$T/user-units" ;;
  list-units*) while read -r n; do echo "$n loaded failed failed x"; done < "$T/failed-units" ;;
  "show kb-sync.service"*) date ;;
  *) exit 1 ;;   # kb-sync not failed, backrest not enabled
esac
S
stub df <<'S'
#!/bin/sh
echo "Use%"; cat "$T/disk"
S
stub free <<'S'
#!/bin/sh
echo "Mem: 100 0 0 0 0 $(cat "$T/mem")"
S
# runs the command as the caller, in the fixture home, with the stubs kept ahead of AGENT_PATH
stub runuser <<'S'
#!/bin/bash
[ -e "$T/runuser-broken" ] && exit 1
shift 3; args=(); for a in "$@"; do case "$a" in PATH=*) a="PATH=$T/bin:/usr/bin:/bin" ;; esac; args+=("$a"); done
HOME="$T/home" exec "${args[@]}"
S
stub curl <<'S'
#!/bin/bash
url=""; body=""; prev=""
for a in "$@"; do case "$a" in http*) url="$a" ;; esac; [ "$prev" = --data-raw ] && body="$a"; prev="$a"; done
case "$url" in
  http://127.0.0.1:*) exec /usr/bin/curl "$@" ;;
  http://hc.invalid/check*)
    leg=up; [ "$url" = http://hc.invalid/check/fail ] && leg=FAIL
    if [ -e "$T/refuse-$leg" ]; then echo "undelivered $leg" >> "$T/pings"; exit 22; fi
    echo "$leg $body" | sed -E 's/^(up ok) .*/\1/' >> "$T/pings" ;;
  *) echo "UNEXPECTED $url" >> "$T/pings"; exit 1 ;;
esac
S

conf(){ { echo "HC_URL=http://hc.invalid/check"; echo "ROSTER_FILE=$t/roster"; [ $# -eq 0 ] || printf '%s\n' "$@"; } > "$t/conf"; }
reset(){ conf; rm -f "$t"/{state,topic-down,runuser-broken,refuse-up,refuse-FAIL}
  : > "$t/state"; : > "$t/failed-units"; : > "$t/user-units"; : > "$t/unhealthy"; echo " 10%" > "$t/disk"; echo 80 > "$t/mem"; }
failed_units(){ printf '%s\n' "$@" > "$t/failed-units"; }
run(){ : > "$t/pings"; env -u DISK_MAX PATH="$t/bin:$PATH" T="$t" "$t/monitor" "$@" > "$t/out" 2>&1; cat "$t/pings"; }
legs(){ run "$@" | cut -d' ' -f1 | paste -sd' '; }     # just the check's states, in order

reset
expect "a healthy host sends one heartbeat" "up ok" "$(run)"

# --- one problem: heartbeat first, then the alarm, and nothing that would alarm twice ---------------
reset; failed_units a.service
expect "a problem seen once is only noted" "up pending: failed-units:a.service" "$(run)"
run | tail -1 > "$t/last"
expect "seen twice it alarms" "FAIL failed-units:a.service" "$(cat "$t/last")"
expect "still there: no change of state, so no second message" "FAIL" "$(legs)"
: > "$t/failed-units"
expect "gone: the check goes green" "up ok" "$(run)"

# --- a new problem while the alarm is already red ----------------------------------------------------
reset; failed_units a.service; run >/dev/null; run >/dev/null
conf "MONITOR_EXPECT_CONTAINERS='n8n-1 gone'"
expect "new problem, first sight: the alarm stays as it is" "FAIL" "$(legs)"
out="$(run)"
expect "new problem, confirmed: green then red, so a new message goes out" "up FAIL" "$(cut -d' ' -f1 <<< "$out" | paste -sd' ')"
expect "the new message names the new problem" "1" "$(tail -1 <<< "$out" | grep -c 'missing-container:gone')"
expect "and is sent once" "FAIL" "$(legs)"

reset; failed_units a.service; run >/dev/null; run >/dev/null; failed_units a.service b.service; run >/dev/null
expect "a second failed unit is a new problem too" "up FAIL" "$(legs)"
expect "and is sent once too" "FAIL" "$(legs)"

reset; echo "web.1.abcdefghij0123456789klmno" > "$t/unhealthy"; run >/dev/null; run >/dev/null
echo "web.1.zyxwvutsrq9876543210ponml" > "$t/unhealthy"; run >/dev/null
expect "a service that restarts under a new task id is the same problem" "FAIL" "$(legs)"

# --- numbers that move are not new problems ----------------------------------------------------------
reset; echo " 95%" > "$t/disk"; run >/dev/null; run >/dev/null
echo " 96%" > "$t/disk"; run >/dev/null
expect "only the disk percentage moved: no new message" "FAIL" "$(legs)"

# --- one problem replaced by another ------------------------------------------------------------------
reset; failed_units a.service; run >/dev/null; failed_units b.service
expect "a different problem is not confirmed by the one before it" "up pending: failed-units:b.service" "$(run)"

# A crash loop: unhealthy at one cycle, missing at the next. No name is there twice in a row, the host is broken all the time.
reset; flip(){ if [ "$1" = a ]; then conf; echo "dokploy.1" > "$t/unhealthy"; else conf "MONITOR_EXPECT_CONTAINERS='n8n-1 dokploy'"; : > "$t/unhealthy"; fi; }
flip a; run >/dev/null; flip b; run >/dev/null; flip a
expect "a problem that changes name at every cycle alarms at the third" "FAIL" "$(run | tail -1 | cut -d' ' -f1)"
flip b; expect "and stays red" "FAIL" "$(legs)"
flip a; expect "quietly" "FAIL" "$(legs)"
reset; for u in a b c; do failed_units $u.service; run >/dev/null; done; all=""
for u in a b c a b c; do failed_units $u.service; all="$all $(legs)"; done
expect "three names that take turns: told once, then red and quiet" " FAIL FAIL FAIL FAIL FAIL FAIL" "$all"
failed_units d.service; run >/dev/null; touch "$t/refuse-up"; run >/dev/null; rm "$t/refuse-up"
expect "a problem confirmed meanwhile, its 'up' ping lost: told at the next cycle" "up FAIL" "$(legs)"
reset; failed_units a.service; run >/dev/null; : > "$t/failed-units"; run >/dev/null; failed_units b.service; run >/dev/null; failed_units c.service
expect "a healthy cycle in between starts the count again" "up pending: failed-units:c.service" "$(run)"

reset; failed_units a.service; run >/dev/null; run >/dev/null; failed_units b.service; run >/dev/null
touch "$t/refuse-up"; run >/dev/null; rm "$t/refuse-up"
expect "a replaced by b, b's 'up' ping lost: told at the next cycle" "up FAIL" "$(legs)"

reset; failed_units a.service b.service; run >/dev/null; run >/dev/null
failed_units a.service; run >/dev/null; failed_units a.service b.service; run >/dev/null
expect "a problem that blinks for one cycle is not told again" "FAIL" "$(legs)"
failed_units a.service; run >/dev/null; run >/dev/null; failed_units a.service b.service; run >/dev/null
expect "one that was really gone and came back is" "up FAIL" "$(legs)"

# --- memory does not wait for a second look ------------------------------------------------------------
reset; echo 5 > "$t/mem"
expect "low memory alarms at first sight" "FAIL mem-avail:5%" "$(run | tail -1)"
reset; failed_units a.service; run >/dev/null; run >/dev/null; echo 5 > "$t/mem"
expect "also when the alarm is already red" "up FAIL" "$(legs)"

# --- a message that did not go out is tried again ----------------------------------------------------
for leg in up FAIL; do
  reset; failed_units a.service; run >/dev/null; run >/dev/null; failed_units a.service b.service; run >/dev/null
  touch "$t/refuse-$leg"; run >/dev/null; rm "$t/refuse-$leg"
  expect "new problem whose '$leg' ping was lost: told at the next cycle" "up FAIL" "$(legs)"
done

# --- dry run ---------------------------------------------------------------------------------------------
reset; failed_units a.service
expect "a dry run sends nothing" "" "$(run --dry-run)"
expect "a dry run leaves an empty state empty" "" "$(cat "$t/state")"
run >/dev/null; cp "$t/state" "$t/before"; : > "$t/failed-units"; run --dry-run >/dev/null
expect "a dry run leaves a pending problem pending" "$(cat "$t/before")" "$(cat "$t/state")"

# --- HTTP reachability --------------------------------------------------------------------------------------
cat > "$t/web.py" <<'P'
import http.server, sys
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self): self.send_error(404)
    def log_message(self, *a): pass
s = http.server.HTTPServer(("127.0.0.1", 0), H); print(s.server_port, flush=True); s.serve_forever()
P
python3 -I "$t/web.py" > "$t/port" & web=$!
for _ in $(seq 50); do [ -s "$t/port" ] && break; sleep 0.1; done
closed="$(python3 -I -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])')"
reset; conf "MONITOR_HTTP_CHECKS='proxy=http://127.0.0.1:$closed'"
expect "nothing listens on the port: http-down" "up pending: http-down:proxy" "$(run)"
reset; conf "MONITOR_HTTP_CHECKS='proxy=http://127.0.0.1:$(cat "$t/port")'"
expect "a server that answers 404 is up" "up ok" "$(run)"

# --- the checks run as an agent ----------------------------------------------------------------------------
reset; touch "$t/topic-down"
expect "a topic that is down is named" "up pending: topics-down[fakeagent]:one" "$(run)"
reset; echo "mcp.service" > "$t/user-units"
expect "a failed user unit is named" "up pending: user-units[fakeagent]:mcp.service" "$(run)"
reset; touch "$t/runuser-broken"
expect "the command as the agent cannot start: a problem, not a healthy agent" "up pending: agent-check-failed[fakeagent]" "$(run)"

exit $fail
