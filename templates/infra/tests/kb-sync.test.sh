#!/usr/bin/env bash
# Fixture tests for scripts/kb-sync and for the time limit of the jobs our timers start. Run as any
# user: tests/kb-sync.test.sh
# git, runuser and getent are stubs first on PATH, and the roster is a temp file: no real clone is pulled.
set -uo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT
fail=0
expect(){ if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1 (expected '$2', got '$3')"; fail=1; fi; }

mkdir -p "$t/bin"; base="$t/home/github/acme-labs"; mkdir -p "$base"/{a-stalled,b-fine}/.git
echo fakeagent > "$t/roster"
printf '#!/bin/sh\necho "$2:x:1:1::%s:/bin/bash"\n' "$t/home" > "$t/bin/getent"
printf '#!/bin/sh\nshift 3\nexec "$@"\n' > "$t/bin/runuser"
cat > "$t/bin/git" <<'S'
#!/bin/sh
case "$2" in *a-stalled*) [ -e "$T/stall" ] && exec sleep 60 ;; esac
echo "$2" >> "$T/pulled"
S
chmod +x "$t"/bin/*
run(){ : > "$t/pulled"; PATH="$t/bin:$PATH" T="$t" ROSTER_FILE="$t/roster" KB_SYNC_PULL_TIMEOUT=1 timeout 10 bash "$here/scripts/kb-sync" > "$t/out" 2>&1; echo $?; }

expect "nothing stalls: both repos pulled, exit 0" "0 2" "$(run) $(wc -l < "$t/pulled")"
touch "$t/stall"
expect "one pull hangs: the run still ends, exit 0" "0" "$(run)"
expect "and the repo after it is pulled" "1" "$(grep -c b-fine "$t/pulled")"
expect "and the stalled one is logged as a skip that says why" "1" "$(grep -c 'a-stalled: skip(timed out' "$t/out")"

# systemd gives a oneshot no start limit: a job that hangs stays "activating", its timer never fires
# again, and it is not a failed unit, so nothing reports it.
for tm in "$here"/systemd/*.timer; do
  sv="${tm%.timer}.service"
  grep -q '^Type=oneshot' "$sv" || continue
  expect "$(basename "$sv") has a time limit" "1" "$(grep -cE '^TimeoutStartSec=[0-9]+$' "$sv")"
done

exit $fail
