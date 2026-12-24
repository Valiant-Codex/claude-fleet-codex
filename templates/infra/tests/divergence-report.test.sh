#!/usr/bin/env bash
# Fixture tests for the end of scripts/agentic-divergence-check: the updates section and the report it
# sends. Run as any user: tests/divergence-report.test.sh
# The part under test is extracted from the script itself (from the updates header to the end), so the
# test cannot drift from what runs daily. apt, docker, curl and sleep are shadowed: nothing is
# refreshed and nothing is sent.
set -uo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT
fail=0
expect(){ if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1"; printf '     expected: %s\n     got:      %s\n' "${2//$'\n'/ // }" "${3//$'\n'/ // }"; fail=1; fi; }

section="$t/section.sh"
sed -n '/^echo "== updates =="/,$p' "$here/scripts/agentic-divergence-check" > "$section"
expect "section extracted from the live script" "1" "$(grep -q 'UPDATE_HC_URL' "$section" && grep -q 'apt-get' "$section" && echo 1)"

mkdir -p "$t/lib/reports"
reset(){ rm -rf "$t/lib"; mkdir -p "$t/lib/reports"; : > "$t/apt"; echo 0 > "$t/apt-get-fails"; LATEST=v1.0.0; TOLD="$t/lib/divergence-told"
  rm -f "$t"/refuse-*; }
run(){ # $@ = drift findings raised before the updates section; prints the pings
  : > "$t/pings"
  ( FAILS=0; DRIFT_LOG=""; DRIFT_NAMES=""; UPDATE_HC_URL=http://hc.invalid/upd; DIVERGENCE_TOLD_FILE="${TOLD:-}"
    eval "$(grep -E '^drift\(\)' "$here/scripts/agentic-divergence-check")"
    for d in "$@"; do drift "$d"; done
    sleep(){ :; }
    # like the real one: a source that cannot be fetched is only a warning, exit 0, without Error-Mode=any
    apt-get(){ local n; n="$(cat "$t/apt-get-fails")"; [ "$n" -gt 0 ] || return 0
      echo $((n-1)) > "$t/apt-get-fails"; [[ " $* " == *" APT::Update::Error-Mode=any "* ]] && return 100; return 0; }
    apt(){ echo "Listing..."; cat "$t/apt"; }
    docker(){ case "${DOCKER:-dokploy}" in dokploy) echo "dokploy/dokploy:v1.0.0" ;; none) [ "$1" = info ] ;; down) return 1 ;; esac; }
    curl(){ local url="" body="" prev="" a leg=up
      for a in "$@"; do case "$a" in http*) url="$a" ;; esac; [ "$prev" = --data-raw ] && body="$a"; prev="$a"; done
      case "$url" in
        */releases/latest) echo "\"tag_name\": \"$LATEST\"," ;;
        http://hc.invalid/upd*) [ "$url" = http://hc.invalid/upd/fail ] && leg=FAIL
          [ -e "$t/refuse-$leg" ] && return 22
          # lost once: a call without --retry is lost for good, one with it gets through
          if [ -e "$t/lose-once-$leg" ] && [[ " $* " != *" --retry "* ]]; then return 28; fi
          echo "$leg $body" >> "$t/pings" ;;
        *) echo "UNEXPECTED $url" >> "$t/pings" ;;
      esac; }
    source "$section" ) > "$t/out" 2>&1
  echo $? > "$t/rc"; cat "$t/pings"
}
legs(){ run "$@" | cut -d' ' -f1 | paste -sd' '; }
A="repo-a [agent-a]: 2 commit(s) behind origin"; A3="repo-a [agent-a]: 3 commit(s) behind origin"; B="repo-b [agent-a]: branch has no upstream"

# --- a host without Dokploy ----------------------------------------------------------------------------
reset
expect "docker answers and has no Dokploy: a clean day" "up" "$(DOCKER=none legs)"
expect "docker does not answer: unknown, so drift" "up FAIL" "$(DOCKER=down legs)"

# --- one message for each new finding ----------------------------------------------------------------
reset
expect "a clean day is one success" "up" "$(legs)"
expect "and exits 0" "0" "$(cat "$t/rc")"
expect "a first finding is told" "FAIL" "$(run "$A" | tail -1 | cut -d' ' -f1)"
expect "and exits 1" "1" "$(cat "$t/rc")"
expect "the same finding the next day: no change of state, so no second message" "FAIL" "$(legs "$A")"
expect "the same finding with another count: still the same" "FAIL" "$(legs "$A3")"
expect "a new finding while red: green then red, so a new message goes out" "up FAIL" "$(legs "$A" "$B")"
expect "and is told once" "FAIL" "$(legs "$A" "$B")"
run "$A" >/dev/null
expect "one that went and came back is told again" "up FAIL" "$(legs "$A" "$B")"
expect "everything fixed: one success" "up" "$(legs)"

# Only the counts are left out of a name: two findings that differ by a number in their own name are two.
W="kb-agent-ops-a: work/fix"; H="is open and its last commit is"; S="(stale after 7) — update it or close it"
reset; run "$W-141.md $H 8 days old $S" >/dev/null
expect "a day older is the same finding" "FAIL" "$(legs "$W-141.md $H 9 days old $S")"
expect "another file that differs by one digit is new" "up FAIL" "$(legs "$W-141.md $H 9 days old $S" "$W-142.md $H 8 days old $S")"
reset; run "repo-a [agent-a]: CHANGELOG head 1.2.0 but latest tag v1.1.0" >/dev/null
expect "another version is new" "up FAIL" "$(legs "repo-a [agent-a]: CHANGELOG head 1.3.0 but latest tag v1.2.0")"
M="repo-a: auto-memory index is"; over="over the runtime's read limit"
reset; run "$M 25100B / 190 lines — $over" >/dev/null
expect "the memory index that grew a little is the same finding" "FAIL" "$(legs "$M 25230B / 191 lines — $over")"
reset; run "repo-a: docs/x.md:41 names dormant agent 'bob'" >/dev/null
expect "the same line further down is the same finding" "FAIL" "$(legs "repo-a: docs/x.md:43 names dormant agent 'bob'")"

reset; LATEST=v1.1.0; run >/dev/null
expect "a pending Dokploy release is told once" "FAIL" "$(legs)"
expect "a finding that comes while it is pending is told" "up FAIL" "$(legs "$B")"
LATEST=v1.2.0
expect "a newer release is a new finding" "up FAIL" "$(legs "$B")"

reset; LATEST=v1.1.0; run >/dev/null
echo "openssl/noble-security 3.0.2 amd64 [upgradable from: 3.0.1]" > "$t/apt"
expect "a security update that comes while red is told" "up FAIL" "$(legs)"
expect "and is told once" "FAIL" "$(legs)"
echo "curl/noble-security 8.1 amd64 [upgradable from: 8.0]" >> "$t/apt"
expect "a second package is told too" "up FAIL" "$(legs)"

for leg in up FAIL; do
  reset; run "$A" >/dev/null; touch "$t/refuse-$leg"; run "$A" "$B" >/dev/null; rm "$t/refuse-$leg"
  expect "new finding whose '$leg' ping was lost: told the next day" "up FAIL" "$(legs "$A" "$B")"
done

reset; run "$A" >/dev/null; touch "$t/lose-once-FAIL"
expect "a /fail lost once is sent again: the success before it must not be the last word" "up FAIL" "$(legs "$A" "$B")"
rm "$t/lose-once-FAIL"; reset; run "$A" >/dev/null; touch "$t/refuse-FAIL"; run "$A" "$B" >/dev/null; rm "$t/refuse-FAIL"
expect "a /fail lost for good after the success: the journal says the check is green" "1" "$(grep -c 'the check now reads GREEN' "$t/out")"

reset; run "$A" >/dev/null
expect "the unit's run remembers what it told, counts left out" "1" "$(grep -c '^repo-a \[agent-a\]: N commit(s) behind origin' "$t/lib/divergence-told")"
reset; TOLD=""
expect "a run by hand (no DIVERGENCE_TOLD_FILE) reports as before" "FAIL" "$(legs "$A")"
expect "and leaves no memory of it" "reports" "$(ls -A "$t/lib")"

# --- a package list that could not be refreshed ----------------------------------------------------------
reset; echo 99 > "$t/apt-get-fails"
expect "apt-get update failing is a finding" "1" "$(run | tail -1 | grep -c 'DRIFT: updates: apt-get update failed')"
expect "the count is still printed" "1" "$(grep -c '^20.*OS: 0 upgradable' "$t/out")"
reset; echo 1 > "$t/apt-get-fails"
expect "failing once and then working is not" "up" "$(legs)"


# --- a frontmatter finding is a finding like the others: named, so a new one is told -----------------
fn="$(sed -n '/^check_frontmatter(){/,/^}/p' "$here/scripts/agentic-divergence-check")"
if [ -n "$fn" ]; then
  mkdir -p "$t/kb"; echo 'no frontmatter' > "$t/kb/x.md"
  names="$( FAILS=0; DRIFT_LOG=""; DRIFT_NAMES=""; eval "$(grep -E '^drift\(\)' "$here/scripts/agentic-divergence-check")"; eval "$fn"; runuser(){ while [ "$1" != -- ]; do shift; done; shift; "$@"; }
    check_frontmatter "$t/kb" brain >/dev/null 2>&1; printf '%s' "$DRIFT_NAMES" )"
  expect "a file without frontmatter is in the compared names" "1" "$(grep -c 'x.md' <<< "$names")"
else expect "frontmatter function found" 1 0; fi

exit $fail
