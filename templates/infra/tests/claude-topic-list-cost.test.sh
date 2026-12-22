#!/usr/bin/env bash
# `claude-topic list --json` reads the conversations on disk at most once, however many topics there are.
# It used to read every transcript again for each topic: 8 s for four topics, 18 s for eleven (2026-12-16),
# and a console that calls it waits for it. What is counted is bytes: /proc/<pid>/io of the calling shell, which
# includes every child it has waited for, so the test does not care how the reading is done.
# The rows are checked beside it: a transcript can name more than one bridge (the bridge a topic is on is
# the LAST one its conversation names; a conversation counts for every bridge it was ever on).
set -uo pipefail
ct="$(cd "$(dirname "$0")/.." && pwd)/bin/claude-topic"
t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT
fail=0
expect() {  # name want got
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1 (expected '$2', got '$3')"; fail=1; fi; }

repo="$t/home/github/acme-labs/kb-agent-test-$(id -un)"; proj="$t/home/.claude/projects"
mkdir -p "$t/bin" "$repo/deploy" "$t/home/.config/agent" "$t/home/.claude/sessions" "$proj/p" "$proj/q"
sid() { printf '%08d-0000-4000-8000-000000000000' "$1"; }
talk() {  # talk <folder> <sid> <minutes old> <bridge>...
  local f="$proj/$1/$2.jsonl" sid="$2" age="$3" b; shift 3
  printf '{"type":"user","sessionId":"%s","text":"a \\"bridge-session\\" in the prose"}\n' "$sid" > "$f"
  for b in "$@"; do printf '{"type":"bridge-session","sessionId":"%s","bridgeSessionId":"%s"}\n' "$sid" "$b" >> "$f"; done
  printf '{"type":"bridge-session", cut short\n' >> "$f"
  touch -d "$age minutes ago" "$f"; }

talk p "$(sid 1)" 60 cse_A            # `one` is stored here...
talk q "$(sid 2)" 10 cse_A            # ...but this is the newest conversation on its bridge
talk p "$(sid 3)" 20 cse_C cse_B      # `two`: moved from bridge C to bridge B
talk p "$(sid 4)" 30 cse_D            # `three`
for k in one:1 two:3 three:4 blank:; do
  printf '%s\tTopic %s\n' "${k%:*}" "${k%:*}" >> "$repo/deploy/topics.tsv"
  [ -z "${k#*:}" ] || printf '%s\t%s\n' "${k%:*}" "$(sid "${k#*:}")" >> "$t/home/.config/agent/topics.state"
done
# The weight: conversations on no bridge at all, which can only be told apart by reading them whole.
for n in 11 12 13 14; do
  yes '{"type":"assistant","text":"a line of an ordinary conversation, long enough to weigh something"}' \
    | head -c 5000000 > "$proj/q/$(sid "$n").jsonl"
done
disk="$(cat "$proj"/*/*.jsonl | wc -c)"

cat > "$t/bin/systemctl" <<'EOS'
#!/bin/sh
case "$*" in
  *list-units*) for k in one two three blank; do echo "claude-topic@$k.service loaded inactive dead"; done ;;
  *is-active*)  echo inactive; exit 3 ;;
  *is-enabled*) echo enabled ;;
  *MainPID*)    echo 0 ;;
esac
EOS
printf '#!/bin/sh\necho "[]"\n' > "$t/bin/claude"; chmod +x "$t/bin/systemctl" "$t/bin/claude"

run() { HOME="$t/home" PATH="$t/bin:$PATH" "$ct" "$@"; }
read_bytes="$(HOME="$t/home" PATH="$t/bin:$PATH" bash -c '"$0" list --json > "$1" 2>/dev/null
  while read -r k v; do [ "$k" = rchar: ] && echo "$v"; done < "/proc/$$/io"' "$ct" "$t/list.json")"
row() { python3 -c '
import json, sys
r = {r["key"]: r for r in json.load(open(sys.argv[1]))["topics"]}[sys.argv[2]]
print(r["bridge"], r["newest_on_bridge"], r["drift"])' "$t/list.json" "$1"; }

expect "the count sees the reading (at least one pass over the disk)" 1 "$([ "$read_bytes" -ge "$disk" ] && echo 1)"
echo "     conversations on disk: $disk bytes; read by one list: $read_bytes"
expect "four topics, one pass over the conversations"   1 "$([ "$read_bytes" -lt $((disk * 3 / 2)) ] && echo 1)"

expect "a newer conversation on the bridge is found"    "cse_A $(sid 2) yes" "$(row one)"
expect "two bridges in one file: the last one is the topic's" "cse_B $(sid 3) no" "$(row two)"
expect "a topic alone on its bridge"                    "cse_D $(sid 4) no"  "$(row three)"
expect "no stored conversation: nothing derived"        "  unanchored"       "$(row blank)"

# The same question asked one topic at a time gives the same answer.
for k in one two three blank; do
  expect "status --porcelain agrees on '$k'" "$(row "$k")" \
    "$(run status "$k" --porcelain | awk -F'\t' '{v[$1]=$2} END{print v["bridge"], v["newest_on_bridge"], v["drift"]}')"
done
# A conversation counts for a bridge it has left: put `three` on bridge C, where only file 3 ever was.
talk p "$(sid 4)" 30 cse_C
expect "a file counts for every bridge it names, not only its first or last" "$(sid 3)" \
  "$(run status three --porcelain | awk -F'\t' '$1=="newest_on_bridge"{print $2}')"
run list --json > "$t/list.json" 2>/dev/null
expect "... in the list too"                            "cse_C $(sid 3) yes" "$(row three)"

exit "$fail"
