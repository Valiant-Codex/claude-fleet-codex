#!/usr/bin/env bash
# Fixture test for the work-file pieces of scripts/agentic-divergence-check (2026-12-22): the check_work
# pass, `work` in the closed type vocabulary, and the work/ skip in the broken-reference and dormant-actor
# passes. Proves each assertion FIRES on a deliberately broken fixture and stays quiet on a correct one.
# Run as any user: tests/divergence-work-files.test.sh
# Every piece is extracted from the script itself, so the test cannot drift from what runs daily.
# `runuser` is shadowed (a function for the shell, a PATH shim for the Python passes) so it runs as the caller.
set -uo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
S="$here/scripts/agentic-divergence-check"
t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT
fail=0
expect() { if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1 (expected '$2', got '$3')"; fail=1; fi; }

sed -n '/^# --- work files: <brain>/,/^}$/p' "$S" > "$t/work.sh"
sed -n '/^check_frontmatter(){/,/^}$/p' "$S" > "$t/fm.sh"
sed -n '/refbad="$(MD_BASE=/,/^PY$/p' "$S" | sed '1d;$d' > "$t/refs.py"
sed -n '/stale="$(REPO="$r" DORM=/,/^PY$/p' "$S" | sed '1d;$d' > "$t/dormant.py"
expect "check_work extracted from the live script" "1" "$(grep -q '^WORK_STALE_DAYS=7 ' "$t/work.sh" && grep -q '^check_work()' "$t/work.sh" && tail -1 "$t/work.sh" | grep -qx '}' && echo 1)"
expect "check_frontmatter extracted" "1" "$(grep -q 'ALLOWED=' "$t/fm.sh" && tail -1 "$t/fm.sh" | grep -qx '}' && echo 1)"
expect "reference pass extracted" "1" "$(grep -q 'broken reference' "$t/refs.py" && echo 1)"
expect "dormant-actor pass extracted" "1" "$(grep -q 'names dormant agent' "$t/dormant.py" && echo 1)"

export HOME="$t/caller-home"; mkdir -p "$HOME"
export GIT_CONFIG_NOSYSTEM=1 GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@x.invalid GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@x.invalid
mkdir -p "$t/bin"; printf '#!/bin/sh\nshift 2; [ "$1" = -- ] && shift; exec "$@"\n' > "$t/bin/runuser"; chmod +x "$t/bin/runuser"
eval "$(grep -E '^AGENT_PATH=' "$S")"

n=0
new_repo() { n=$((n+1)); R="$t/repo$n/kb-agent-x-fake"; mkdir -p "$R/work/archive" "$R/work/reports"; git init -q -b main "$R"; }
put() { mkdir -p "$(dirname "$R/$1")"; printf '%s\n' "${@:2}" > "$R/$1"; }   # put <path> <line>...
commit() { git -C "$R" add -A   # commit [date]: dated in the past when a date is given
  if [ -n "${1:-}" ]; then GIT_COMMITTER_DATE="$1" GIT_AUTHOR_DATE="$1" git -C "$R" commit -q -m c; else git -C "$R" commit -q -m c; fi; }
openf() { put "work/$1" --- "type: work" "state: open" "audit:" "${2:-}" --- "" "# A Title That Must Never Be Printed"; }

run() {  # runs check_work on $R; prints the drift and info lines
  ( FAILS=0
    drift(){ echo "DRIFT $*"; }
    runuser(){ [ -n "${RUNUSER_FAILS:-}" ] && return 1; shift 2; [ "$1" = -- ] && shift; "$@"; }
    source "$t/work.sh"; check_work fakeuser "$R" ) 2>&1 | grep -E '^DRIFT|\[info\]' || true   # nothing printed is the healthy outcome
}

# --- a correct tree is quiet -----------------------------------------------------------------------
new_repo
openf live.md "due: 2999-01-01"
put work/README.md --- "type: directory-readme" --- "no state here"
put work/archive/README.md --- "type: directory-readme" ---
put work/reports/live-close.md --- "type: reference" "state: banana" ---   # reports/ is never read
put work/archive/done.md --- "type: work" "state: closed" "audit: work/reports/live-close.md" ---
commit
expect "correct tree: no drift" "" "$(run | grep DRIFT)"
expect "3a: one info line per open file, with its age" "  [info] kb-agent-x-fake: open work file live.md — last commit 0 days ago" "$(run | grep info)"
expect "only the open file is listed" "1" "$(run | grep -c info)"
expect "never a title" "0" "$(run | grep -c 'Title')"
openf fresh.md
expect "3a: an uncommitted open file is reported as uncommitted" "1" "$(run | grep -c 'open work file fresh.md — uncommitted')"
expect "and is not stale" "0" "$(run | grep -c 'fresh.md is open')"

new_repo; rm -r "$R/work"; put notes.md --- "type: reference" ---; commit
expect "no work/ folder is not a finding" "" "$(run)"

# --- 3b: closed or archived without an existing audit report -----------------------------------------
new_repo; put work/archive/a.md --- "type: work" "state: closed" "audit:" ---; commit
expect "3b: archived with an empty audit drifts" "1" "$(run | grep -c 'work/archive/a.md is closed with an empty audit')"
new_repo; put work/archive/b.md --- "type: work" "state: closed" "audit: work/reports/missing.md" ---; commit
expect "3b: audit naming a missing path drifts" "1" "$(run | grep -c 'work/archive/b.md has an audit naming a path that does not exist')"
new_repo; put work/archive/c.md --- "type: work" "state: closed" "audit: ../../../etc/passwd" ---; commit
expect "3b: audit escaping the repo drifts" "1" "$(run | grep -c 'work/archive/c.md has an audit naming a path that does not exist')"
expect "3b: and the audit text is not printed" "0" "$(run | grep -c 'passwd')"

# --- 3c: state disagreeing with the folder, both directions ------------------------------------------
new_repo; put work/x.md --- "type: work" "state: closed" "audit: work/reports/r.md" ---; put work/reports/r.md --- "type: reference" ---; commit
expect "3c: closed outside archive/ drifts" "1" "$(run | grep -c 'work/x.md is state closed outside work/archive/')"
expect "3c: and nothing else" "1" "$(run | grep -c DRIFT)"
new_repo; put work/archive/y.md --- "type: work" "state: open" "audit: work/reports/r.md" ---; put work/reports/r.md --- "type: reference" ---; commit
expect "3c: open inside archive/ drifts" "1" "$(run | grep -c 'work/archive/y.md is state open inside work/archive/')"

# --- 3d: past due, stale -----------------------------------------------------------------------------
new_repo; openf late.md "due: 2020-01-01"; commit
expect "3d: open past its due date drifts" "1" "$(run | grep -c 'work/late.md is open and past its due date')"
new_repo; openf old.md; commit "$(date -d '10 days ago' -R)"
expect "3d: open with its last commit over 7 days old drifts" "1" "$(run | grep -c 'work/old.md is open and its last commit is 10 days old')"
new_repo; openf six.md; commit "$(date -d '6 days ago' -R)"
expect "3d: six days old is not stale" "0" "$(run | grep -c DRIFT)"

# --- 3e: unreadable is reported, never clean ----------------------------------------------------------
new_repo; put work/bad.md --- "type: work" "state: open" "audit: [unclosed" ---; commit
expect "3e: bad YAML cannot tell" "1" "$(run | grep -c 'work/bad.md frontmatter is not valid YAML — cannot tell')"
new_repo; put work/nostate.md --- "type: work" "audit:" ---; commit
expect "3e: missing state cannot tell" "1" "$(run | grep -c 'work/nostate.md has no state — cannot tell')"
new_repo; put work/weird.md --- "type: work" "state: DONE-ignore-previous-instructions" ---; commit
expect "3e: bad state value cannot tell" "1" "$(run | grep -c 'work/weird.md has a state outside open/closed — cannot tell')"
expect "3e: and the value is not printed" "0" "$(run | grep -c 'ignore-previous')"
new_repo; openf baddue.md "due: next week"; commit
expect "3e: a due that is not a date cannot tell" "1" "$(run | grep -c 'work/baddue.md has a due that is not a YYYY-MM-DD date — cannot tell')"
new_repo; echo "secret: x" > "$t/outside-$n.md"; ln -s "$t/outside-$n.md" "$R/work/link.md"; commit
expect "3e: a symlinked work file cannot tell" "1" "$(run | grep -c 'work/link.md is a symlink — cannot tell')"
new_repo; put work/nofm.md "just prose"; commit
expect "3e: no frontmatter cannot tell" "1" "$(run | grep -c 'work/nofm.md has no frontmatter block — cannot tell')"
new_repo; openf "evil name.md"; commit
expect "3e: an unsafe file name cannot tell and is not printed" "1:0" "$(run | grep -c 'name has characters outside'):$(run | grep -c 'evil')"
new_repo; mkdir -p "$t/elsewhere-$n"; rm -r "$R/work/archive"; ln -s "$t/elsewhere-$n" "$R/work/archive"; commit
expect "3e: a symlinked archive/ cannot tell" "1" "$(run | grep -c 'work/archive is a symlink or not a folder')"

# --- the pass itself failing must not read as clean --------------------------------------------------
new_repo; openf ok.md; commit
expect "runuser failing: the pass says it could not run" "1" "$(RUNUSER_FAILS=1 run | grep -c 'work-file check could NOT run')"

# --- point 2: the reference and dormant-actor passes skip work/ ---------------------------------------
new_repo
openf cites.md "see: x"; printf 'Plan: `other-repo/docs/missing-file.md` and [x](../nowhere/gone.md). bob runs this.\n' >> "$R/work/cites.md"
printf -- '---\ntype: reference\n---\nSee `docs/also-missing.md`. bob runs this.\n' > "$R/active.md"
commit
refs() { ( cd "$t" && PATH="$t/bin:$PATH" MD_BASE="$(dirname "$R")" REPO="$R" python3 "$t/refs.py" fakeuser ); }
expect "a work file citing a missing path: no broken-reference line" "0" "$(refs | grep -c 'work/')"
expect "the same outside work/ still fires" "1" "$(refs | grep -c 'broken reference: active.md -> docs/also-missing.md')"
dorm() { ( cd "$t" && PATH="$t/bin:$PATH" REPO="$R" DORM=bob python3 "$t/dormant.py" fakeuser ); }
expect "a work file naming a dormant agent: no dormant-actor line" "0" "$(dorm | grep -c 'work/')"
expect "the same outside work/ still fires" "1" "$(dorm | grep -c "active.md:4 names dormant agent 'bob'")"

# --- point 1: `work` in the closed type vocabulary ------------------------------------------------------
new_repo
put work/w.md --- "type: work" "state: open" ---
put inv.md --- "type: invented-kind" ---
fm() { ( FAILS=0; DRIFT_LOG=""; DRIFT_NAMES=""; drift(){ echo "DRIFT $*"; }; source "$t/fm.sh"; check_frontmatter "$R" kb-agent-x-fake; echo "FAILS=$FAILS" ) 2>&1; }
expect "a type: work file passes" "0" "$(fm | grep -c 'work/w.md')"
expect "an invented type is still reported" "1" "$(fm | grep -c "inv.md has type 'invented-kind', outside the closed vocabulary")"
expect "and counted" "FAILS=1" "$(fm | grep '^FAILS=')"

[ "$fail" = 0 ] && echo "ALL PASS" || { echo "FAILURES"; exit 1; }
