#!/usr/bin/env bash
# Fixture tests for step 5 of scripts/provision-agent, the agent's systemd unit. Run as any user: tests/provision-agent.test.sh
# Step 5 is extracted from the script and run on a temp folder; the script itself is never run.
set -uo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
src="$here/scripts/provision-agent"
t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT
fail=0
expect(){ if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1 (expected '$2', got '$3')"; fail=1; fi; }

# The agent could plant a link in its home: root must not write there, only the agent through asU. This grep knows the usual spellings, not
# all of them (a redirection after asU or echo passes); for step 5 the run with a dead asU, below, covers the rest.
expect "no line of the script uses the agent's home directly, in the usual spellings" "" \
  "$(grep -nE '\$(\{)?(H|BASE|UNITS?|SRC_STYLE|SRC_SETTINGS)\b' "$src" | grep -vE '^[0-9]+:(\s*#|\s*(if |else |UNTRACKED_SKILLS="\$\()?asU |\s*echo |(BASE|UNITS|SRC_STYLE|SRC_SETTINGS)="|\[ -n "\$\{H:-\}" \]|  REG=|  < "\$INFRA/)')"

{ grep '^fail()' "$src"; sed -n '/^# 5)/,/^# 6)/p' "$src"; } > "$t/step5"
expect "step 5 extracted from the live script" "1" "$(grep -c '^UNITS=' "$t/step5")"
mkdir -p "$t/infra/systemd" "$t/home"; echo new > "$t/infra/systemd/claude-topic@.service"
d="$t/home/.config/systemd/user"; unit="$d/claude-topic@.service"
step5(){ ( set -euo pipefail; umask 077; U=agent H="$t/home" INFRA="$t/infra"; asU(){ [ "${dead:-}" ] || timeout 5 bash --noprofile --norc -c "$*"; }; source "$t/step5" ) > "$t/out" 2>&1; echo $?; }

expect "the unit is written, readable, with nothing left over" "0 new 644 1" "$(step5) $(cat "$unit") $(stat -c %a "$unit") $(ls "$d" | wc -l)"
echo old > "$unit"; expect "an old one is replaced" "0 new" "$(step5) $(cat "$unit")"
echo keep > "$t/other"; ln -sf "$t/other" "$unit"
expect "a link in its place is replaced, not followed" "0 new keep" "$(step5) $(cat "$unit") $(cat "$t/other")"
mkfifo "$unit.new"; expect "a pipe planted there does not hang it" "0" "$(step5)"
mkdir -p "$d/default.target.wants"; touch "$d/claude-topic-rotate-on-boot.service"; ln -s ../claude-topic-rotate-on-boot.service "$d/default.target.wants/"
echo old > "$unit"; before="$(find "$t/home" | sort | sha256sum)"
expect "with asU doing nothing, nothing in the home changes" "0 old same" "$(dead=1 step5) $(cat "$unit") $([ "$before" = "$(find "$t/home" | sort | sha256sum)" ] && echo same)"
expect "the retired unit and its link are removed" "0 0" "$(step5) $(find "$d" -name '*rotate*' | wc -l)"
rm "$unit"; mkdir "$unit"
expect "a unit that cannot be written stops it, and says so" "1 1" "$(step5) $(grep -c 'FATAL: could not write' "$t/out")"

exit $fail
