#!/usr/bin/env bash
# Fixture tests for the two naming changes in bin/claude-topic (2026-12-02):
#   - `key-for` / one-argument `new`: the key is derived from the display name;
#   - `list --json` publishes `app_name`, the name set in the Claude app (nameSource "user").
# Every case that refuses is paired with one that accepts, so a verb that always fails cannot pass.
#
# The list case fakes the cgroup join through CT_PROC_ROOT: systemd refuses a transient unit named
# after the existing claude-topic@ template, so a real one cannot be started here.
set -uo pipefail
ct="$(cd "$(dirname "$0")/.." && pwd)/bin/claude-topic"
t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT
fail=0
expect() {  # name want got
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1 (expected '$2', got '$3')"; fail=1; fi; }

repo="$t/home/github/acme-labs/kb-agent-test-$(id -un)"
mkdir -p "$repo/deploy" "$t/home/.config/agent" "$t/home/.claude/sessions" "$t/home/.claude/projects"
: > "$repo/deploy/topics.tsv"; : > "$t/home/.config/agent/topics.state"
kf() { HOME="$t/home" "$ct" key-for "$1" 2>/dev/null; }

# --- key derivation -------------------------------------------------------------------------------
expect "plain name"                 "quarterly-report"  "$(kf 'Quarterly Report')"
expect "accents folded, not dropped" "citta-co-ops"     "$(kf 'Città & Co. (Ops)')"
expect "no leading dash survives"    "x-y"              "$(kf '--x  y--')"
long="$(kf 'One two three four five six seven eight nine ten')"
expect "capped at 40 characters"     "1"                "$([ ${#long} -le 40 ] && echo 1)"
expect "no trailing dash after cap"  "1"                "$(case "$long" in *-) ;; *) echo 1 ;; esac)"
printf 'quarterly-report\tQuarterly Report\n' > "$repo/deploy/topics.tsv"
expect "registered key is skipped"   "quarterly-report-2" "$(kf 'Quarterly Report')"
printf 'quarterly-report-2\t11111111-2222-3333-4444-555555555555\n' > "$t/home/.config/agent/topics.state"
expect "key with a stored sessionId is skipped (it would RESUME)" "quarterly-report-3" "$(kf 'Quarterly Report')"
HOME="$t/home" "$ct" key-for '!!! ???' >/dev/null 2>&1; rc=$?
expect "a name with no letters or digits is refused" "1" "$rc"
HOME="$t/home" "$ct" key-for 'ok' >/dev/null 2>&1; rc=$?
expect "and a normal one is accepted"                "0" "$rc"
HOME="$t/home" "$ct" new >/dev/null 2>&1; rc=$?
expect "new with no argument is still a usage error" "2" "$rc"

# --- app_name in list --json ----------------------------------------------------------------------
key="cttest"; pid=999999
printf '%s\tTest Registry Name\n' "$key" > "$repo/deploy/topics.tsv"
mkdir -p "$t/bin" "$t/proc/$pid"
printf '0::/user.slice/user-1.slice/user@1.service/app.slice/claude-topic@%s.service\n' "$key" > "$t/proc/$pid/cgroup"
printf '#!/bin/sh\n[ "$1" = agents ] && printf %s\n' "'[{\"pid\": $pid, \"name\": \"agent-99\", \"status\": \"idle\"}]'" > "$t/bin/claude"
chmod +x "$t/bin/claude"
field() { HOME="$t/home" PATH="$t/bin:$PATH" CT_PROC_ROOT="$t/proc" "$ct" list --json 2>/dev/null | python3 -c '
import json,sys
for r in json.load(sys.stdin)["topics"]:
    if r["key"] == sys.argv[1]: print(r.get(sys.argv[2]))' "$key" "$1"; }

printf '{"pid":%s,"name":"Name Given In The App","nameSource":"user"}\n' "$pid" > "$t/home/.claude/sessions/$pid.json"
expect "the cgroup join works in the fixture"      "agent-99"           "$(field agents_name)"
expect "a user-set name is published as app_name" "Name Given In The App" "$(field app_name)"
printf '{"pid":%s,"name":"agent-99","nameSource":"derived"}\n' "$pid" > "$t/home/.claude/sessions/$pid.json"
expect "a derived name is not"                     "None"               "$(field app_name)"
rm -f "$t/home/.claude/sessions/$pid.json"
expect "no session file: no app_name, no crash"    "None"               "$(field app_name)"

exit "$fail"
