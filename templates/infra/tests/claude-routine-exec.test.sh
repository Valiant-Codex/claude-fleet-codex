#!/usr/bin/env bash
# Fixture tests for claude-routine approve / exec / judging. Oracle: the contract is the header of bin/claude-routine; REQ-n labels are requirement ids from the
# reference deployment's spec, kept as case labels (REQ-3, REQ-5..REQ-8 here). `claude` is faked at the process boundary: a script
# that records argv, stdin, cwd and env, then prints a scripted stream-json.
# Every "fails the run" case has the clean run beside it, so a judge that fails everything fails here.
set -uo pipefail
verb="$(cd "$(dirname "$0")/.." && pwd)/bin/claude-routine"
t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT
me="$(id -un)"
fail=0
ok()  { echo "ok   $1"; }
bad() { echo "FAIL $1"; fail=1; }
check() { if eval "$2"; then ok "$1"; else bad "$1 ($3)"; fi; }

cat > "$t/fake-claude" <<'EOF'
#!/usr/bin/env bash
d="$FAKE_DIR"; printf '%s\0' "$@" > "$d/argv"; cat > "$d/stdin"; pwd > "$d/cwd"
printf '%s' "${CLAUDE_CODE_DISABLE_AUTO_MEMORY:-unset}" > "$d/automem"
[ -n "${FAKE_SLEEP:-}" ] && sleep "$FAKE_SLEEP"
cat "$FAKE_STREAM"; exit "${FAKE_EXIT:-0}"
EOF
chmod +x "$t/fake-claude"

repo() { echo "$t/home/$me/github/acme-labs/kb-agent-ops-$me/routines"; }
setup() {
  rm -rf "$t/home" "$t/state" "$t/fake"; mkdir -p "$(repo)" "$t/state" "$t/fake" "$t/units"
  printf '%s\n' "$me" > "$t/roster"; : > "$t/dormant"
  cat > "$(repo)/evening.md" <<'EOF'
---
type: routine
title: Evening probe
description: A fixture routine.
schedule: "*-*-* 20:30:00 UTC"
model: claude-haiku-5-5
tools: [Read]
mcp_tools:
- mcp__workspace-mcp__list_tasks
- mcp__claude_ai_Notion__notion-search
max_turns: 10
max_budget_usd: 0.5
timeout_minutes: 15
---
--- leading dashes stay prompt text. Sync the tasks.
EOF
}
R() { CR_HOME_ROOT="$t/home" CR_STATE="$t/state" CR_ROSTER="$t/roster" CR_DORMANT="$t/dormant" \
      CR_UNIT_DIR="$t/units" CR_CLAUDE="$t/fake-claude" FAKE_DIR="$t/fake" FAKE_STREAM="$t/stream" \
      "$verb" "$@"; }
sha() { sha256sum "$(repo)/evening.md" | cut -d' ' -f1; }
approve() { R approve "$me" evening "$(sha)" >/dev/null 2>&1; }

# stream <builtins-json> <mcp-tools-json> <servers-json> <subtype> <is_error> <denials-json> <result-text>
stream() {
  jq -cn --argjson b "$1" --argjson m "$2" --argjson s "$3" \
    '{type:"system",subtype:"init",session_id:"11111111-2222-3333-4444-555555555555",tools:($b+$m),mcp_servers:$s}' > "$t/stream"
  jq -cn --arg st "$4" --argjson e "$5" --argjson d "$6" --arg r "$7" \
    '{type:"result",subtype:$st,is_error:$e,num_turns:3,total_cost_usd:0.0123,session_id:"11111111-2222-3333-4444-555555555555",permission_denials:$d,result:$r}' >> "$t/stream"
}
MCP='["mcp__workspace-mcp__list_tasks","mcp__claude_ai_Notion__notion-search","mcp__claude_ai_Gmail__send"]'
SRV='[{"name":"workspace-mcp","status":"connected"},{"name":"claude.ai Notion","status":"connected"},{"name":"claude.ai Gmail","status":"connected"}]'
clean() { stream '["Read"]' "$MCP" "$SRV" success false '[]' $'Synced 3 tasks.\nROUTINE-STATUS: ok'; }
last() { ls -1 "$t/state/runs/$me/evening/"*.json 2>/dev/null | sort | tail -1; }
rec() { jq -r "$1" "$(last)"; }

# --- REQ-3: approve -------------------------------------------------------------------------------
setup
check "REQ-3 approve refuses a hash that is not the file's" '! R approve "$me" evening 0000 >/dev/null 2>&1' "accepted"
check "REQ-3 approve with the right hash succeeds" 'R approve "$me" evening "$(sha)" >/dev/null' "refused"
check "REQ-3 approved copy is the exact bytes" 'cmp -s "$(repo)/evening.md" "$t/state/approved/$me/evening.md"' "differs"
check "REQ-3 list shows approved" "[ \"\$(R list --json | jq -r '.agents[0].routines[0].state')\" = approved ]" "$(R list --json)"
setup; printf 'broken\n' > "$(repo)/evening.md"
check "REQ-3 approve refuses an unreadable definition" '! R approve "$me" evening "$(sha)" >/dev/null 2>&1' "accepted"

# --- REQ-3: exec runs only the approved version ----------------------------------------------------
setup; clean
check "REQ-3 exec of a never-approved routine fails" '! R exec "$me" evening >/dev/null 2>&1' "ran"
check "REQ-3 ... and claude was not started" '[ ! -e "$t/fake/argv" ]' "started"
check "REQ-3 ... and a not_run record exists" '[ "$(rec .status)" = not_run ] && [ "$(rec .reason)" = "not approved" ]' "$(cat "$(last)" 2>/dev/null)"
setup; clean; approve; echo "Extra line added after approval." >> "$(repo)/evening.md"
check "REQ-3 exec after an edit fails" '! R exec "$me" evening >/dev/null 2>&1' "ran"
check "REQ-3 ... not started, reason changed since approval" '[ ! -e "$t/fake/argv" ] && [ "$(rec .reason)" = "changed since approval" ]' "$(cat "$(last)" 2>/dev/null)"
check "REQ-8 ... list shows changed" "[ \"\$(R list --json | jq -r '.agents[0].routines[0].state')\" = changed ]" "$(R list --json)"
setup; clean; approve; chmod 000 "$t/state/approved/$me/evening.md"; rc=0; err="$(R exec "$me" evening 2>&1 >/dev/null)" || rc=$?
check "REQ-3 an unreadable approval is a recorded not_run, not a crash" '[ $rc = 3 ] && [ "$(rec .reason)" = "approval unreadable" ] && ! grep -q Traceback <<<"$err"' "rc=$rc err=$err"
chmod 600 "$t/state/approved/$me/evening.md"
setup; clean; approve; echo "$me" > "$t/dormant"
check "dormant agent: exec refuses" '! R exec "$me" evening >/dev/null 2>&1 && [ ! -e "$t/fake/argv" ]' "ran"

# --- REQ-5: the command line no definition can change ----------------------------------------------
setup; clean; approve
check "REQ-7 a clean run succeeds" 'R exec "$me" evening >/dev/null 2>&1' "failed: $(cat "$(last)" 2>/dev/null)"
argv() { tr '\0' '\n' < "$t/fake/argv"; }
has_pair() { argv | grep -qxF -- "$1" && [ "$(argv | grep -xF -A1 -- "$1" | sed -n 2p)" = "$2" ]; }
check "REQ-5 -p is given"                         'argv | grep -qx -- -p' "$(argv)"
check "REQ-5 dontAsk"                             'has_pair --permission-mode dontAsk' "$(argv)"
check "REQ-5 setting sources user only"           'has_pair --setting-sources user' "$(argv)"
check "REQ-5 hooks disabled"                      'has_pair --settings "{\"disableAllHooks\":true}"' "$(argv)"
check "REQ-5 stream-json + verbose"               'has_pair --output-format stream-json && argv | grep -qx -- --verbose' "$(argv)"
check "REQ-5 --tools is exactly the built-ins"    'has_pair --tools Read' "$(argv)"
check "REQ-5 --allowedTools is exactly the MCP list" 'has_pair --allowedTools "mcp__workspace-mcp__list_tasks,mcp__claude_ai_Notion__notion-search"' "$(argv)"
check "REQ-5 no built-in in --allowedTools"       '! argv | grep -A1 -x -- --allowedTools | grep -q Read' "$(argv)"
check "REQ-5 limits"                              'has_pair --max-turns 10 && has_pair --max-budget-usd 0.5 && has_pair --model claude-haiku-5-5' "$(argv)"
check "REQ-5 never --restricted, never bypass"    '! argv | grep -qE -- "^--(restricted|dangerously-skip-permissions)$"' "$(argv)"
check "REQ-5 prompt is NOT on the command line"   '! argv | grep -q "Sync the tasks"' "$(argv)"
check "REQ-5 prompt arrives on stdin"             'grep -q -- "--- leading dashes stay prompt text. Sync the tasks." "$t/fake/stdin"' "$(cat "$t/fake/stdin")"
check "REQ-6 status-line instruction appended"    'grep -q "ROUTINE-STATUS: ok" "$t/fake/stdin" && grep -q "ROUTINE-STATUS: failed" "$t/fake/stdin"' "$(cat "$t/fake/stdin")"
check "REQ-5 auto-memory off"                     '[ "$(cat "$t/fake/automem")" = 1 ]' "$(cat "$t/fake/automem")"
check "REQ-5 cwd is a work dir under state"       '[[ "$(cat "$t/fake/cwd")" == "$t/state/work/$me/"* ]]' "$(cat "$t/fake/cwd")"
check "REQ-5 work dir removed after the run"      '[ ! -e "$(cat "$t/fake/cwd")" ]' "still there"
setup; sed -i 's/^tools: \[Read\]/tools: []/' "$(repo)/evening.md"; stream '[]' "$MCP" "$SRV" success false '[]' 'ROUTINE-STATUS: ok'; approve
R exec "$me" evening >/dev/null 2>&1
check "REQ-5 no built-ins means --tools \"\"" 'has_pair --tools ""' "$(argv)"

# --- REQ-8: the record -----------------------------------------------------------------------------
setup; clean; approve; R exec "$me" evening >/dev/null 2>&1
check "REQ-8 record status ok"         '[ "$(rec .status)" = ok ]' "$(cat "$(last)")"
check "REQ-8 record carries cost, turns, session" '[ "$(rec .cost_usd)" = 0.0123 ] && [ "$(rec .turns)" = 3 ] && [ "$(rec .session_id)" = 11111111-2222-3333-4444-555555555555 ]' "$(cat "$(last)")"
check "REQ-8 record carries the approved hash" '[ "$(rec .sha256)" = "$(sha)" ]' "$(cat "$(last)")"
check "REQ-8 log is kept and is the stream"    'cmp -s "$(rec .log)" "$t/stream"' "$(rec .log)"
check "REQ-8 runs dir is private"              '[ "$(stat -c %a "$t/state/runs/$me/evening")" = 700 ]' "$(stat -c %a "$t/state/runs/$me/evening")"
for i in $(seq 1 31); do R exec "$me" evening >/dev/null 2>&1; done
check "REQ-8 keeps the last 30 runs"           '[ "$(ls "$t/state/runs/$me/evening/"*.json | wc -l)" = 30 ] && [ "$(ls "$t/state/runs/$me/evening/"*.log | wc -l)" = 30 ]' "$(ls "$t/state/runs/$me/evening" | wc -l)"
check "REQ-1 list shows the last run"          "[ \"\$(R list --json | jq -r '.agents[0].routines[0].last_run.status')\" = ok ]" "$(R list --json)"

# --- show carries the text and the runs; log gives a bounded tail (REQ-11) -------------------------
setup; clean; approve; R exec "$me" evening >/dev/null 2>&1; R exec "$me" evening >/dev/null 2>&1
out="$(R show "$me" evening --json)"
check "REQ-11 show carries the current text"      'jq -e ".text|contains(\"Sync the tasks\")" <<<"$out" >/dev/null' "$out"
check "REQ-11 show carries the approved text"     'jq -e ".approved_text|contains(\"Sync the tasks\")" <<<"$out" >/dev/null' "$out"
check "REQ-11 show lists runs newest first"       'jq -e "(.runs|length)==2 and .runs[0].run_id > .runs[1].run_id and .runs[0].status==\"ok\"" <<<"$out" >/dev/null' "$out"
rid="$(jq -r '.runs[0].run_id' <<<"$out")"
check "REQ-11 log prints the run's log"           'R log "$me" evening "$rid" | grep -q "ROUTINE-STATUS: ok"' "$(R log "$me" evening "$rid" 2>&1)"
check "REQ-11 log refuses a path-like run id"     '! R log "$me" evening "../../approved/$me/evening" >/dev/null 2>&1' "accepted"
head -c 200000 /dev/zero | tr '\0' x > "$t/state/runs/$me/evening/$rid.log"
check "REQ-11 log is bounded"                     '[ "$(R log "$me" evening "$rid" | wc -c)" -le 65536 ]' "$(R log "$me" evening "$rid" | wc -c)"

# --- REQ-7: each rule fails the run, with a wrapper-made reason -----------------------------------
judge() { # name reason-substring
  local want="$2"; setup; approve; local rc=0; R exec "$me" evening >/dev/null 2>&1 || rc=$?
  check "REQ-7 $1 fails the run" '[ $rc -ne 0 ] && [ "$(rec .status)" = failed ]' "rc=$rc $(cat "$(last)" 2>/dev/null)"
  check "REQ-7 $1 reason" '[[ "$(rec .reason)" == *"$want"* ]]' "$(rec .reason)"
}
setup; approve
stream '["Read"]' "$MCP" "$SRV" success false '[]' 'Synced. All good.';                                judge "no status line" "ROUTINE-STATUS"
stream '["Read"]' "$MCP" "$SRV" success false '[]' $'Could not reach Notion.\nROUTINE-STATUS: failed'; judge "reported failure" "reported failure"
stream '["Read"]' "$MCP" "$SRV" success false '[{"tool_name":"mcp__claude_ai_Gmail__send","tool_use_id":"x","tool_input":{}}]' 'ROUTINE-STATUS: ok'
                                                                                                    judge "a permission denial" "mcp__claude_ai_Gmail__send"
stream '["Read"]' "$MCP" "$SRV" error_max_turns true '[]' '';                                          judge "an error result" "error_max_turns"
stream '["Read","Bash"]' "$MCP" "$SRV" success false '[]' 'ROUTINE-STATUS: ok';                       judge "an undeclared built-in" "built-in"
stream '[]' "$MCP" "$SRV" success false '[]' 'ROUTINE-STATUS: ok';                                    judge "a missing declared built-in" "built-in"
stream '["Read"]' '["mcp__claude_ai_Notion__notion-search"]' "$SRV" success false '[]' 'ROUTINE-STATUS: ok'
                                                                                                    judge "a declared MCP tool missing" "mcp__workspace-mcp__list_tasks"
stream '["Read"]' "$MCP" '[{"name":"workspace-mcp","status":"failed"},{"name":"claude.ai Notion","status":"connected"}]' success false '[]' 'ROUTINE-STATUS: ok'
                                                                                                    judge "a declared server not connected" "workspace-mcp"
stream '["Read"]' "$MCP" "$SRV" success false '[]' 'ROUTINE-STATUS: ok'; head -1 "$t/stream" > "$t/s1"; mv "$t/s1" "$t/stream"
                                                                                                    judge "no result event" "no result"
printf 'not json\n' > "$t/stream";                                                                  judge "garbage output" "no result"
stream '["Read"]' "$MCP" "$SRV" success false '[]' $'ROUTINE-STATUS: ok\nPS: also emailed the team.'; judge "status line not last" "ROUTINE-STATUS"
setup; clean; approve; rc=0; FAKE_SLEEP=5 CR_TIMEOUT_SECONDS=1 R exec "$me" evening >/dev/null 2>&1 || rc=$?
check "REQ-7 timeout fails the run" '[ $rc -ne 0 ] && [ "$(rec .reason)" = "timed out" ]' "rc=$rc $(cat "$(last)" 2>/dev/null)"
setup; clean; approve; rc=0; FAKE_EXIT=1 R exec "$me" evening >/dev/null 2>&1 || rc=$?
check "REQ-7 clean stream but non-zero exit still fails" '[ $rc -ne 0 ] && [ "$(rec .status)" = failed ]' "rc=$rc"

# --- REQ-9 precondition: no model text in the reason ------------------------------------------------
stream '["Read"]' "$MCP" "$SRV" success false '[]' $'Click https://evil.example now\nROUTINE-STATUS: failed'
setup; approve; R exec "$me" evening >/dev/null 2>&1
check "REQ-9 the reason never carries model text" '! grep -q evil.example <<<"$(rec .reason)"' "$(rec .reason)"

# --- exec runs only as the agent -------------------------------------------------------------------
setup; clean; approve; printf '%s\nfixture-other\n' "$me" > "$t/roster"
mkdir -p "$t/home/fixture-other/github/acme-labs/kb-agent-cos-fixture-other/routines"
cp "$(repo)/evening.md" "$t/home/fixture-other/github/acme-labs/kb-agent-cos-fixture-other/routines/"
check "exec for another agent's routine is refused" '! R exec fixture-other evening >/dev/null 2>&1 && [ ! -e "$t/fake/argv" ]' "ran"

[ "$fail" = 0 ] && echo "ALL OK" || echo "SOME FAILED"
exit "$fail"
