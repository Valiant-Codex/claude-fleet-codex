#!/usr/bin/env bash
# Fixture tests for bin/claude-topic-session-hook. Each case proves either that it writes or that it
# refuses; a suite of only-refusal cases would pass against a hook that never writes.
# The child path is run directly (_CT_HOOK_CHILD=1) so the test can wait for it.
set -uo pipefail
hook="$(cd "$(dirname "$0")/.." && pwd)/bin/claude-topic-session-hook"
t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT
old=11111111-2222-3333-4444-555555555555; new=22222222-2222-3333-4444-555555555555
nested=33333333-2222-3333-4444-555555555555; other=44444444-2222-3333-4444-555555555555
mkdir -p "$t/bin"; printf '#!/bin/sh\necho "$*" >> "%s/log"\n' "$t" > "$t/bin/logger"; chmod +x "$t/bin/logger"
fail=0

setup() {  # fresh HOME: topic `clients` stored on $old, whose transcript is on bridge X
  rm -rf "$t/home"; mkdir -p "$t/home/.config/agent" "$t/home/.claude/projects/p" "$t/home/.claude/sessions" "$t/run"
  printf 'clients\t%s\nideas\t%s\n' "$old" "$other" > "$t/home/.config/agent/topics.state"
  printf '{"type":"bridge-session","sessionId":"%s","bridgeSessionId":"cse_X"}\n' "$old" > "$t/home/.claude/projects/p/$old.jsonl"
  printf '{"type":"bridge-session","sessionId":"%s","bridgeSessionId":"cse_Y"}\n' "$other" > "$t/home/.claude/projects/p/$other.jsonl"
}
transcript() { printf '{"type":"custom-title","customTitle":"Clients","sessionId":"%s"}\n' "$1" > "$t/home/.claude/projects/p/$1.jsonl"; }
sessfile() { printf '{"pid":%s,"sessionId":"%s","bridgeSessionId":"%s"}\n' "$1" "$2" "$3" > "$t/home/.claude/sessions/$1.json"; }
run() {  # sid source
  printf '{"session_id":"%s","source":"%s","transcript_path":"%s"}' "$1" "$2" "$t/home/.claude/projects/p/$1.jsonl" \
    | HOME="$t/home" XDG_RUNTIME_DIR="$t/run" PATH="$t/bin:$PATH" _CT_HOOK_CHILD=1 CT_HOOK_WAIT_SECS=2 "$hook"; }
stored() { awk -F'\t' '$1=="clients"{print $2}' "$t/home/.config/agent/topics.state"; }
expect() {  # name want got
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1 (expected $2, got $3)"; fail=1; fi; }

# The 2026-10-16 case: /clear, transcript has no bridge line yet, the process's session file has it.
setup; transcript "$new"; sessfile 4242 "$new" session_X; run "$new" clear
expect "fresh /clear is recorded from the session file"  "$new" "$(stored)"
expect "the other topic is untouched" "$other" "$(awk -F'\t' '$1=="ideas"{print $2}' "$t/home/.config/agent/topics.state")"

# Before this fix: same /clear, no session file — the hook can only refuse. Proves the file is what fires.
setup; transcript "$new"; run "$new" clear
expect "without the session file it refuses"             "$old" "$(stored)"

# The transcript path still works on its own (a topic start, bridge line already written).
setup; printf '{"type":"bridge-session","sessionId":"%s","bridgeSessionId":"cse_X"}\n' "$new" > "$t/home/.claude/projects/p/$new.jsonl"
run "$new" startup
expect "bridge line in the transcript is still enough"   "$new" "$(stored)"

# A nested `claude -p` inside the topic: the topic's session file is on bridge X but names $old,
# the nested run's own file has no bridge. Must NOT be written over the topic.
setup; transcript "$nested"; sessfile 4242 "$old" session_X; sessfile 5151 "$nested" ""; run "$nested" startup
expect "nested run does not borrow the parent's bridge"  "$old" "$(stored)"

# A session file on a bridge no topic is stored on: refuse, loudly.
setup; transcript "$new"; sessfile 4242 "$new" session_Z; : > "$t/log"; run "$new" clear
expect "unknown bridge refuses"                          "$old" "$(stored)"
grep -q 'matches no row' "$t/log" && echo "ok   unknown bridge is logged" || { echo "FAIL unknown bridge not logged"; fail=1; }

exit "$fail"
