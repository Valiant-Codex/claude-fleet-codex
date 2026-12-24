#!/usr/bin/env bash
# Fixture tests for `claude-topic rename <key> "<name>"` (2026-12-02): the registry row
# changes, is committed, and the topic is forked so the Claude app shows the new name.
# Every refusal is paired with the accepting case, and each refusal checks that nothing changed.
#
# systemd is faked by a `systemctl` on PATH, and the topic's process by a real child process whose
# command line contains "claude" (the wrapper finds it with `pgrep -P <MainPID> -f claude`). A fake
# `restart` writes the session file a forked claude would write: new sessionId, new bridge.
set -uo pipefail
ct="${CT:-$(cd "$(dirname "$0")/.." && pwd)/bin/claude-topic}"   # CT= to run against another copy
t="$(mktemp -d)"
fail=0
expect() {  # name want got
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1 (expected '$2', got '$3')"; fail=1; fi; }

key=cttest
A=11111111-2222-3333-4444-555555555555
B=66666666-7777-8888-9999-000000000000
home="$t/home"; repo="$home/github/acme-labs/kb-agent-test-$(id -un)"
mkdir -p "$repo/deploy" "$home/.config/agent" "$home/.claude/sessions" "$home/.claude/projects/-x" "$t/bin"
: > "$home/.claude/projects/-x/$A.jsonl"
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t

# A parent with a child named claude-fake: the parent is the unit's MainPID.
bash -c '(exec -a claude-fake sleep 300) & wait' </dev/null >/dev/null 2>&1 & parent=$!
trap 'pkill -P $parent 2>/dev/null; kill $parent 2>/dev/null; rm -rf "$t"' EXIT   # children first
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
  stop)       echo stop >> "$t/calls" ;;
  start)      echo start >> "$t/calls"; [ ! -f "$t/start_fails" ] ;;
  restart)    echo restart >> "$t/calls"
              [ -f "$t/restart_fails" ] && exit 1
              printf '{"sessionId":"$B","bridgeSessionId":"session_NEW"}' > "$home/.claude/sessions/$cp.json" ;;
  *)          exit 0 ;;
esac
EOF
chmod +x "$t/bin/systemctl"
# claude -p --resume <sid> "/rename <name>": log the arguments and the working directory.
cat > "$t/bin/claude" <<EOF
#!/usr/bin/env bash
printf '%s|' "\$@" >> "$t/claude_args"; echo "\$PWD" > "$t/claude_cwd"
[ -f "$t/claude_fails" ] && exit 1; exit 0
EOF
chmod +x "$t/bin/claude"

reset() {  # a running topic on conversation A, registry "Old Name" committed
  rm -rf "$repo/.git" "$home/.config/agent/fork-next" "$t/calls" "$t/restart_fails" "$t/claude_args" "$t/claude_fails"
  printf '%s\tOld Name\n' "$key" > "$repo/deploy/topics.tsv"
  git -C "$repo" init -q && git -C "$repo" add deploy/topics.tsv && git -C "$repo" commit -qm init
  printf '%s\t%s\n' "$key" "$A" > "$home/.config/agent/topics.state"
  : > "$home/.config/agent/topics.rotated"
  printf '{"sessionId":"%s","bridgeSessionId":"session_OLD"}' "$A" > "$home/.claude/sessions/$cp.json"
  echo active > "$t/svc_state"
}
run() { HOME="$home" PATH="$t/bin:$PATH" "$ct" "$@" > "$t/out" 2> "$t/err"; echo $?; }
reg()      { cut -f2 "$repo/deploy/topics.tsv"; }
calls()    { [ -f "$t/calls" ] && paste -sd, "$t/calls" || true; }

# --- refusals: nothing may change -----------------------------------------------------------------
for bad in "$(printf 'A\tB')" "$(printf 'A\nB')" "-flag" ""; do
  reset
  expect "bad name $(printf %q "$bad") refused"           "1"        "$(run rename "$key" "$bad")"
  expect "  …registry unchanged"                           "Old Name" "$(reg)"
  expect "  …no stop, no restart"                          ""         "$(calls)"
done
reset
expect "unknown key refused"                 "1"        "$(run rename nosuch 'New Name')"
reset; echo inactive > "$t/svc_state"
expect "stopped topic refused (fork would start it)" "1" "$(run rename "$key" 'New Name')"
expect "  …registry unchanged"               "Old Name" "$(reg)"
expect "  …no stop, no restart"              ""         "$(calls)"
reset; rm -f "$home/.claude/projects/-x/$A.jsonl"
expect "no transcript refused"               "1"        "$(run rename "$key" 'New Name')"
expect "  …registry unchanged"               "Old Name" "$(reg)"
: > "$home/.claude/projects/-x/$A.jsonl"
reset
expect "one argument is a usage error"       "2"        "$(run rename "$key")"
reset
expect "same name is a no-op, not an error"  "0"        "$(run rename "$key" 'Old Name')"
expect "  …and does not stop or restart"     ""         "$(calls)"

# --- the accepting case ---------------------------------------------------------------------------
reset
expect "rename accepted"                     "0"          "$(run rename "$key" 'Città Nuova (Test)')"
expect "  …registry row has the new name"    "Città Nuova (Test)" "$(reg)"
expect "  …and it is committed"              "[topic] rename $key" "$(git -C "$repo" log -1 --format=%s)"
expect "  …tree clean after the commit"      ""           "$(git -C "$repo" status --porcelain)"
expect "  …stopped, then forked"             "stop,restart" "$(calls)"
expect "  …title written into the conversation first" "-p|--resume|$A|/rename Città Nuova (Test)|" "$(cat "$t/claude_args" 2>/dev/null)"
expect "  …from the topic's working directory" "$home"     "$(cat "$t/claude_cwd" 2>/dev/null)"
expect "  …fork marker names the source"     "$A"         "$(cat "$home/.config/agent/fork-next/$key" 2>/dev/null)"
expect "  …state now holds the fork"         "$B"         "$(cut -f2 "$home/.config/agent/topics.state")"
expect "  …source recorded in topics.rotated" "1"         "$(grep -c "$A" "$home/.config/agent/topics.rotated")"
expect "  …prints the new app URL"           "1"          "$(grep -c 'https://claude.ai/code/session_NEW' "$t/out")"

# --- /rename fails: warn and fork anyway (the launch name still reaches a never-retitled session)
reset; touch "$t/claude_fails"
expect "failed /rename still renames"        "0"          "$(run rename "$key" 'New Name')"
expect "  …and still forks"                  "stop,restart" "$(calls)"
expect "  …with a warning"                   "1"          "$(grep -c 'could not write the new title' "$t/err")"

# --- fork fails after the registry changed: say so, and how to finish ------------------------------
reset; touch "$t/restart_fails"
expect "failed fork exits non-zero"          "1"          "$(run rename "$key" 'New Name')"
expect "  …and names the command that finishes it" "1"    "$(grep -c "fork $key" "$t/err")"

# --- a rename made in the app reaches the registry (2026-12-23) -----------------------------------
app() { printf '{"sessionId":"%s","bridgeSessionId":"session_OLD","name":"%s","nameSource":"%s"}' "$A" "$1" "$2" > "$home/.claude/sessions/$cp.json"; }
reset; app 'Nome App (Test)' user
expect "status shows the app's name"         "1"          "$(run status "$key" >/dev/null; grep -c 'display:.*Nome App (Test)' "$t/out")"
expect "  …without writing the registry"     "Old Name"   "$(reg)"
expect "list accepted"                       "0"          "$(run list)"
expect "  …shows the app's name"             "1"          "$(grep -c 'Nome App (Test)' "$t/out")"
expect "  …the name first, the key last"    "1"          "$(grep -cE "^Nome App \(Test\) +active .* $key\$" "$t/out")"
expect "  …copies it into the registry"      "Nome App (Test)" "$(reg)"
expect "  …commits it"                       "[topic] rename $key" "$(git -C "$repo" log -1 --format=%s)"
expect "  …restarts nothing"                 ""           "$(calls)"
run list >/dev/null
expect "  …and a second list commits nothing" "2"         "$(git -C "$repo" rev-list --count HEAD)"
for src in derived auto; do
  reset; app 'ops-50' "$src"; run list >/dev/null
  expect "a $src name is not copied"         "Old Name"   "$(reg)"
done
for bad in '-flag' 'A\tB' 'A\nB' '  '; do
  reset; app "${bad//\\/\\}" user; run list >/dev/null
  expect "app name $(printf %q "$bad") is not copied" "Old Name" "$(reg)"
done
for verb in fork restart stop rotate; do
  reset; app 'Nome App (Test)' user; run "$verb" "$key" >/dev/null
  expect "$verb keeps the app's name"        "Nome App (Test)" "$(reg)"
done
reset; app 'Nome App (Test)' user
expect "rename back to the registry's name is not a no-op" "0" "$(run rename "$key" 'Old Name')"
expect "  …it forks"                         "stop,restart" "$(calls)"

reset; app 'Nome App (Test)' user
expect "rename to the name the app already shows" "0" "$(run rename "$key" 'Nome App (Test)')"
expect "  …still brings the registry up to date" "Nome App (Test)" "$(reg)"
reset; app 'Nome App (Test)' user
printf '#!/bin/sh\nexit 1\n' > "$repo/.git/hooks/pre-commit"; chmod +x "$repo/.git/hooks/pre-commit"
run list >/dev/null; run list >/dev/null
expect "a commit that failed is still reported by the next list" "1" "$(grep -c 'not committed' "$t/out" "$t/err" 2>/dev/null | awk -F: '{s+=$2} END{print s+0}')"
rm -f "$repo/.git/hooks/pre-commit"
reset; app 'Nome App (Test)' user; chmod a-w "$repo/deploy"
expect "a registry that cannot be written does not stop list" "0" "$(run list)"
expect "  …which shows the app's name"           "1"          "$(grep -c 'Nome App (Test)' "$t/out")"
run list >/dev/null
expect "rename with a registry that cannot be written fails" "1" "$(run rename "$key" 'New Name')"
expect "  …and starts the topic again"           "stop,start" "$(calls)"
expect "  …under its old name"                   "Old Name"   "$(reg)"
rm -f "$t/calls"; touch "$t/start_fails"; run rename "$key" 'New Name' >/dev/null; rm -f "$t/start_fails"
expect "  …and says so when it does not start"   "1"          "$(grep -c 'did NOT start again' "$t/err")"
chmod u+w "$repo/deploy"

exit "$fail"
