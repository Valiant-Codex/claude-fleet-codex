#!/usr/bin/env bash
# Fixture tests for `claude-topic archive <key>` (2026-12-02): keep the topic's conversation
# where Claude Code's own cleanup never looks, then remove the topic exactly as `remove` does.
# Why it exists: Claude Code deletes conversations idle past cleanupPeriodDays (default 30), so a
# plain `remove` keeps one for about a month. Every refusal checks that nothing changed.
set -uo pipefail
ct="${CT:-$(cd "$(dirname "$0")/.." && pwd)/bin/claude-topic}"   # CT= to run against another copy
t="$(mktemp -d)"
fail=0
expect() {  # name want got
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1 (expected '$2', got '$3')"; fail=1; fi; }

key=cttest
A=11111111-2222-3333-4444-555555555555
home="$t/home"; repo="$home/github/acme-labs/kb-agent-test-$(id -un)"
proj="$home/.claude/projects/-x"
arch="$home/.config/agent/archive"
mkdir -p "$repo/deploy" "$home/.config/agent" "$home/.claude/sessions" "$proj" "$t/bin"
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t

bash -c '(exec -a claude-fake sleep 300) & wait' </dev/null >/dev/null 2>&1 & parent=$!
trap 'pkill -P $parent 2>/dev/null; kill $parent 2>/dev/null; chmod -R u+w "$t" 2>/dev/null; rm -rf "$t"' EXIT
for _ in $(seq 1 20); do cp="$(pgrep -P "$parent" -f claude-fake | head -1)"; [ -n "$cp" ] && break; sleep 0.1; done
[ -n "$cp" ] || { echo "FAIL fixture: no fake claude process"; exit 1; }

cat > "$t/bin/systemctl" <<EOF
#!/usr/bin/env bash
[ "\$1" = --user ] && shift
case "\$1" in
  show-environment) exit 0 ;;
  is-active)  cat "$t/svc_state" ;;
  is-enabled) echo enabled ;;
  list-units) echo "claude-topic@$key.service loaded active running x" ;;
  show)       echo "$parent" ;;
  stop|disable) echo "\$1" >> "$t/calls" ;;
  *)          exit 0 ;;
esac
EOF
chmod +x "$t/bin/systemctl"

reset() {  # a running topic on conversation A, with a transcript and a sub-folder
  chmod -R u+w "$home/.config/agent" 2>/dev/null
  rm -rf "$repo/.git" "$arch" "$t/calls"
  printf '%s\tOld Name\n' "$key" > "$repo/deploy/topics.tsv"
  git -C "$repo" init -q && git -C "$repo" add deploy/topics.tsv && git -C "$repo" commit -qm init
  printf '%s\t%s\n' "$key" "$A" > "$home/.config/agent/topics.state"
  : > "$home/.config/agent/topics.rotated"
  printf '{"sessionId":"%s","bridgeSessionId":"session_OLD"}' "$A" > "$home/.claude/sessions/$cp.json"
  printf '{"type":"user","message":"hello"}\n' > "$proj/$A.jsonl"
  mkdir -p "$proj/$A/subagents"; echo sub > "$proj/$A/subagents/one.jsonl"
  echo active > "$t/svc_state"
}
run()   { HOME="$home" PATH="$t/bin:$PATH" "$ct" "$@" > "$t/out" 2> "$t/err"; echo $?; }
reg()   { cut -f1 "$repo/deploy/topics.tsv" | paste -sd, -; }
calls() { [ -f "$t/calls" ] && paste -sd, "$t/calls" || true; }
dest()  { ls -d "$arch"/*-"$key"-11111111 2>/dev/null | head -1; }

# --- refusals: nothing may change -----------------------------------------------------------------
reset
expect "unknown key refused"                 "1"      "$(run archive nosuch)"
expect "  …no archive written"               ""       "$(dest)"
reset
expect "no argument is a usage error"        "2"      "$(run archive)"
reset; rm -f "$proj/$A.jsonl"
expect "no transcript refused"               "1"      "$(run archive "$key")"
expect "  …points at remove"                 "1"      "$(grep -c "remove $key" "$t/err")"
expect "  …registry unchanged"               "$key"   "$(reg)"
expect "  …not stopped"                      ""       "$(calls)"
reset; mkdir -p "$arch"; chmod 500 "$arch"
expect "unwritable archive refused"          "1"      "$(run archive "$key")"
expect "  …registry unchanged"               "$key"   "$(reg)"
expect "  …not stopped"                      ""       "$(calls)"
reset; mkdir -p "$arch/$(date +%F)-$key-11111111"
expect "existing archive is not overwritten" "1"      "$(run archive "$key")"
expect "  …registry unchanged"               "$key"   "$(reg)"
expect "  …not stopped"                      ""       "$(calls)"

# --- the accepting case ---------------------------------------------------------------------------
reset
expect "archive accepted"                    "0"      "$(run archive "$key")"
d="$(dest)"
expect "  …archive folder made"              "yes"    "$([ -n "$d" ] && [ -d "$d" ] && echo yes)"
expect "  …only the owner can read it"       "700"    "$(stat -c %a "$d" 2>/dev/null)"
expect "  …conversation copied unchanged"    "same"   "$(cmp -s "$proj/$A.jsonl" "$d/$A.jsonl" && echo same)"
expect "  …its sub-folder copied too"        "sub"    "$(cat "$d/$A/subagents/one.jsonl" 2>/dev/null)"
expect "  …record names the topic"           "Old Name" "$(awk -F'\t' '$1=="name"{print $2}' "$d/topic.tsv" 2>/dev/null)"
expect "  …record names the conversation"    "$A"     "$(awk -F'\t' '$1=="session"{print $2}' "$d/topic.tsv" 2>/dev/null)"
expect "  …record names the project folder"  "-x"     "$(awk -F'\t' '$1=="project"{print $2}' "$d/topic.tsv" 2>/dev/null)"
expect "  …stopped before copying, then removed" "stop,disable" "$(calls)"
expect "  …gone from the registry"           ""       "$(reg)"
expect "  …and that is committed"            "[topic] remove $key" "$(git -C "$repo" log -1 --format=%s)"
expect "  …original left where it was"       "yes"    "$([ -f "$proj/$A.jsonl" ] && echo yes)"
expect "  …says where the archive is"        "1"      "$(grep -c "$d" "$t/out")"

exit "$fail"
