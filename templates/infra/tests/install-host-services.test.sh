#!/usr/bin/env bash
# Fixture tests for the read-only preconditions (step 0) of scripts/install-host-services. Run as any
# user: tests/install-host-services.test.sh
# Step 0 is extracted from the script and run against a small clone in a temp folder; the installer
# itself is never run.
set -uo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
src="$here/scripts/install-host-services"
t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT
fail=0
expect(){ if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1 (expected '$2', got '$3')"; fail=1; fi; }

sed -n '/^guard_fail()/,/^echo "  \[ok\] preconditions/p' "$src" | sed "s#^ROSTER_DST=.*#ROSTER_DST=$t/no-roster#" > "$t/step0"
expect "step 0 extracted from the live script" "1" "$(grep -q '^DIRT=' "$t/step0" && grep -c '^echo "  \[ok\] preconditions' "$t/step0")"

export HOME="$t" GIT_CONFIG_NOSYSTEM=1 GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@x.invalid GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@x.invalid
c="$t/infra"; git init -q --bare -b main "$t/origin.git"; git init -q -b main "$c"

# Everything the installer reads from the clone: `inst <mode> <src>`, `inst_self <src>`, "$HERE/<src>".
grep -vE '^\s*#' "$src" | sed -nE 's/^\s*inst [0-9]+ +(\S+).*/\1/p; s/^\s*inst_self +(\S+).*/\1/p; s/.*install .*"\$HERE\/([^"$]+)".*/\1/p' | sort -u > "$t/sources"
expect "the installer's sources are found" "1" "$([ "$(wc -l < "$t/sources")" -gt 15 ] && grep -cx 'fleet-dormant' "$t/sources")"
while read -r f; do mkdir -p "$c/$(dirname "$f")"; echo x > "$c/$f"; done < "$t/sources"
echo x > "$c/README.md"
git -C "$c" add -A; git -C "$c" commit -qm init; git -C "$c" remote add origin "$t/origin.git"; git -C "$c" push -qu origin main 2>/dev/null

# getent answers for the `codex` user: 1 = not on this host, whatever the real one has
PATH="$PATH:/usr/sbin"; user=1; getent(){ [ "$user" = 0 ]; }
step0(){ ( set -euo pipefail; HERE="$c"; source "$t/step0" ) > "$t/out" 2>&1; echo $?; }
expect "a clean, pushed clone passes" "0" "$(step0)"
echo edited > "$c/README.md"
expect "an edit to a file it does not install passes" "0" "$(step0)"
git -C "$c" checkout -q -- README.md

while read -r f; do
  echo edited > "$c/$f"
  expect "an uncommitted $f stops it" "1 1" "$(step0) $(grep -c 'uncommitted or untracked changes' "$t/out")"
  git -C "$c" checkout -q -- "$f"
done < "$t/sources"

# The sudo rule of the optional Codex reviewer: checked only where the `codex` user exists, and before anything is installed.
expect "a broken sudo rule does not matter without the codex user" "0" "$(step0)"
user=0; expect "with the codex user it stops everything" "1 1" "$(step0) $(grep -c 'sudoers does not parse' "$t/out")"
cp "$here/scripts/codex/sudoers" "$c/scripts/codex/sudoers"; git -C "$c" commit -qam sudoers; git -C "$c" push -q 2>/dev/null
expect "the rule as shipped passes" "0" "$(step0)"

exit $fail
