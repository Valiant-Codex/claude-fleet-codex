#!/usr/bin/env bash
# `claude-topic run` waits for the network before it starts claude: any HTTP answer from the API host is
# enough, no answer is not. curl prints 000 when it could not connect, and that used to pass as an answer
# (2026-12-16), so after a reboot a topic could start with Remote Control off and stay unreachable.
# curl, getent, sleep and claude are faked; nothing here touches the network or a real topic.
set -uo pipefail
ct="$(cd "$(dirname "$0")/.." && pwd)/bin/claude-topic"
t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT
fail=0
expect() {  # name want got
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1 (expected '$2', got '$3')"; fail=1; fi; }

repo="$t/home/github/acme-labs/kb-agent-test-$(id -un)"
mkdir -p "$t/bin" "$repo/deploy" "$t/home/.config/agent" "$t/home/.claude/projects"
printf 'one\tTopic One\n' > "$repo/deploy/topics.tsv"
printf '#!/bin/sh\nexit 0\n' > "$t/bin/getent"
printf '#!/bin/sh\necho slept >> "%s/sleeps"\n' "$t" > "$t/bin/sleep"
printf '#!/bin/sh\necho "started $*"\n' > "$t/bin/claude"
# Answers with the next code of $CODES, the last one for ever; like curl, 000 goes with exit 7.
cat > "$t/bin/curl" <<'EOS'
#!/bin/sh
echo asked >> "$T/asks"; n=$(wc -l < "$T/asks"); set -- $CODES
while [ "$n" -gt 1 ] && [ $# -gt 1 ]; do shift; n=$((n - 1)); done
[ -z "${HANGS:-}" ] || /bin/sleep "$HANGS"
printf %s "$1"; [ "$1" != 000 ] || exit 7
EOS
chmod +x "$t/bin"/*
run() {  # run "<codes>": starts the topic with curl answering those codes
  rm -f "$t/asks" "$t/sleeps"; touch "$t/asks" "$t/sleeps"
  T="$t" CODES="$1" HOME="$t/home" PATH="$t/bin:$PATH" CLAUDE_TOPIC_NET_WAIT=6 "$ct" run one >"$t/out" 2>"$t/err"; }
says() { grep -c -- "$1" "$t/$2"; }
count() { wc -l < "$t/$1"; }

run 404
expect "an answer, even a 404: starts at once"         "1 0" "$(count asks) $(count sleeps)"
expect "... with no warning"                           0 "$(says 'not reachable' err)"
expect "... and claude is started"                     1 "$(says 'started --remote-control Topic One' out)"

run 000
expect "no connection at all: waits the whole time"    "2 2" "$(count asks) $(count sleeps)"
expect "... says the host was not reachable"           1 "$(says 'not reachable after 6s' err)"
expect "... and still starts claude"                   1 "$(says 'started --remote-control Topic One' out)"

# A connection that hangs costs curl 5 s a try: they are part of the limit, or 120 s would become 320.
HANGS=4 run 000
expect "the time curl hangs counts towards the limit"  "1 1" "$(count asks) $(count sleeps)"
expect "... and claude is started after it"            1 "$(says 'started --remote-control Topic One' out)"

run "000 200"
expect "a connection that comes up late: waits for it" "2 1" "$(count asks) $(count sleeps)"
expect "... and says how long it took"                 1 "$(says 'network reachable after 3s' err)"

exit "$fail"
