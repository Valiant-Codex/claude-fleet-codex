#!/usr/bin/env bash
# Fixture test for memory-mirror's secret scan: a memory that quotes a key must stop the mirror before
# anything is committed. Run as any user: tests/memory-mirror-secrets.test.sh
# The real script runs for an invented user whose home, brain repo and origin are temp folders (getent
# and runuser are stubs first on PATH). The keys are put together here at run time, so no key-shaped
# text is in this repo.
set -uo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT
fail=0
expect(){ if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1 (expected '$2', got '$3')"; fail=1; fi; }

u=fixture-agent-x; h="$t/home"; mem="$h/.claude/projects/-home-$u/memory"; brain="$h/github/acme-labs/kb-agent-x-$u"
mkdir -p "$t/bin" "$mem" "$brain"
printf '#!/bin/sh\necho "%s:x:1:1::%s:/bin/bash"\n' "$u" "$h" > "$t/bin/getent"
# runs the command as the caller, with the stubs kept ahead of the script's own PATH
printf '#!/bin/bash\nshift 3; a=(); for x in "$@"; do case "$x" in PATH=*) x="PATH=%s/bin:${x#PATH=}" ;; esac; a+=("$x"); done\nexec "${a[@]}"\n' "$t" > "$t/bin/runuser"; chmod +x "$t"/bin/*
export HOME="$h" GIT_CONFIG_NOSYSTEM=1 GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@x.invalid GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@x.invalid
git init -q --bare -b main "$t/origin.git"; git init -q -b main "$brain"
git -C "$brain" commit -q --allow-empty -m init; git -C "$brain" remote add origin "$t/origin.git"; git -C "$brain" push -qu origin main 2>/dev/null
mirror(){ PATH="$t/bin:$PATH" bash "$here/scripts/memory-mirror" "$u" > "$t/out" 2>&1; echo $?; }
pushed(){ git -C "$t/origin.git" rev-list --count main; }

echo '- [A](a.md) — x' > "$mem/MEMORY.md"
echo 'The risk-project-notes-and-other-long-hyphenated-words-here are fine, so is ask-anthropic-about-the-limits-of-the-plan.' > "$mem/a.md"
expect "a memory with no key is mirrored and pushed" "0 2" "$(mirror) $(pushed)"

body="$(printf 'aB3%.0s' $(seq 12))"     # 36 characters
refuses(){ # $1 = what, $2 = the invented key
  echo "The call worked with $2 in the header." > "$mem/a.md"
  expect "$1 stops the mirror" "1 1 2" "$(mirror) $(grep -c 'NOT mirroring' "$t/out") $(pushed)"; }
refuses "a plain sk- key" "sk-$body"
refuses "an Anthropic key" "sk-ant-api03-$body-$body"
refuses "an OpenAI project key" "sk-proj-${body}_$body"
refuses "an OpenAI service account key" "sk-svcacct-$body"
refuses "an OpenAI admin key" "sk-admin-$body"
refuses "an Anthropic key after a line break written as \\n" 'the line was "KEY:\n'"sk-ant-api03-$body\""
refuses "an Anthropic key in a URL-encoded text" "key%3Dsk-ant-api03-$body"
refuses "an Anthropic key after a \\u escape" 'say \u0022'"sk-ant-api03-$body"
refuses "an Anthropic key after a terminal colour code" '\x1b[32m'"sk-ant-api03-$body"
refuses "a password in quotes" 'password="Xk29fLq81mZpT4"'
refuses "a key in JSON" '{"api_key": "Xk29fLq81mZpT4"}'
refuses "a key in JSON inside a string" '{\"api_key\": \"Xk29fLq81mZpT4\"}'
refuses "a quoted name, a bare value" "'token': Xk29fLq81mZpT4"
refuses "a bold label" '**Password:** Xk29fLq81mZpT4'
refuses "a label in backticks" '`api_key`: Xk29fLq81mZpT4'
refuses "a longer variable name" 'AWS_SECRET_ACCESS_KEY="Xk29fLq81mZpT4"'
refuses "an escaped character early in the value" 'password="Xk29\$fLq81mZpT4"'
refuses "JSON escaped twice" '{\\\"api_key\\\": \\\"Xk29fLq81mZpT4\\\"}'
refuses "an Anthropic key without its api03 part" "sk-ant-$body"
refuses "the same after a line break written as code" 'KEY:\n'"sk-ant-$body"
refuses "a quoted value that starts with a slash" '"secret": "/Xk29fLq81mZpT4abc"'
refuses "a bold label, a quoted value that starts with a slash" '**Secret key:** "/Xk29fLq81mZpT4abc"'
refuses "a label with a space" '**API key:** Xk29fLq81mZpT4'
refuses "a label with hyphens" 'client-secret-value: "Xk29fLq81mZpT4"'
refuses "a Google API key" "AIza${body:0:35}"

echo 'Secrets: `/etc/agentic/x.env`; the token: see the runbook; password = none; TOKEN_FILE="/etc/agentic/n8n-x.env".' > "$mem/a.md"; before="$(pushed)"
expect "a path and plain words after the same labels are mirrored" "0 $((before+1))" "$(mirror) $(pushed)"

# A memory written while the job runs: what is pushed is what was scanned.
echo 'nothing secret here any more' > "$mem/a.md"; echo 'a new line' > "$mem/b.md"; echo '- [B](b.md) — y' >> "$mem/MEMORY.md"
printf '#!/bin/sh\n/usr/bin/grep "$@"; rc=$?; echo "%s" > "%s"; exit $rc\n' "password = Xk29fLq81mZpT4" "$mem/a.md" > "$t/bin/grep"; chmod +x "$t/bin/grep"
PATH="$t/bin:$PATH" bash "$here/scripts/memory-mirror" "$u" > "$t/out" 2>&1; rc=$?; rm "$t/bin/grep"
expect "a secret saved after the scan is not pushed by this run" "0 0 1" "$rc $(git -C "$t/origin.git" show main:memory/auto/a.md | grep -c Xk29) $(git -C "$t/origin.git" show main:memory/auto/b.md | grep -c 'new line')"
expect "and is refused by the next" "1" "$(mirror)"
expect "no copy of the memory is left behind" "" "$(ls -A "$h/.claude/projects/-home-$u" | grep -v '^memory$')$(ls -d "${TMPDIR:-/tmp}"/memory-mirror.* 2>/dev/null)"

# The copy is read by its owner only, stays inside the home, and one left by a killed run is removed.
echo 'nothing secret here any more' > "$mem/a.md"; chmod 755 "$mem"; left="$h/.claude/projects/-home-$u/.memory-mirror"; mkdir -p "$left/m"; echo old > "$left/m/old.md"
printf '#!/bin/sh\nstat -c %%a "%s" > "%s"; exec /usr/bin/grep "$@"\n' "$left" "$t/mode" > "$t/bin/grep"; chmod +x "$t/bin/grep"; mirror >/dev/null; rm "$t/bin/grep"
expect "the copy is closed to other users, and the old one is gone" "700 0" "$(cat "$t/mode") $(git -C "$t/origin.git" ls-tree --name-only main:memory/auto | grep -c old.md)"

# A read-only folder of the memory is copied, and the copy can still be removed: two nights in a row.
mkdir -p "$mem/archive"; echo x > "$mem/archive/z.md"; echo '- [Z](z.md) — z' > "$mem/archive/index.md"; echo '- [Archive](archive/index.md) — a' >> "$mem/MEMORY.md"; chmod 555 "$mem/archive"
expect "a read-only folder does not stop the second night" "0 0" "$(mirror) $(mirror)"; chmod 755 "$mem/archive" "$brain/memory/auto/archive"
# Two runs at once: the second leaves the copy of the first alone.
mkdir -p "$left/m"; echo first > "$left/m/mark"; exec 8<"$mem"; flock 8; before="$(pushed)"; echo 'saved beside a run' >> "$mem/b.md"
expect "a run beside another stops and touches nothing" "1 1 $before" "$(mirror 8<&-) $(ls "$left/m/mark" | wc -l) $(pushed)"; exec 8<&-

# What a git hook leaves running does not keep the lock.
printf '#!/bin/sh\nsleep 60 >/dev/null 2>&1 &\necho $! > "%s"\n' "$t/left" > "$brain/.git/hooks/post-commit"; chmod +x "$brain/.git/hooks/post-commit"; echo 'for the hook' >> "$mem/b.md"
expect "a process left by a hook does not stop the next run" "0 0" "$(mirror) $(mirror)"; kill "$(cat "$t/left")"; rm "$brain/.git/hooks/post-commit"

# A file that vanishes during the copy (rsync exit 24) is an agent at work, not a failure; a copy into the brain that fails is one.
real="$(command -v rsync)"
printf '#!/bin/sh\n%s "$@"; case "$*" in *--delete*) exit 0;; *) exit 24;; esac\n' "$real" > "$t/bin/rsync"; chmod +x "$t/bin/rsync"; echo 'saved meanwhile' >> "$mem/b.md"
expect "a file that vanished during the copy does not cancel the night" "0 1" "$(mirror) $(git -C "$t/origin.git" show main:memory/auto/b.md | grep -c meanwhile)"
printf '#!/bin/sh\ncase "$*" in *--delete*) exit 11;; esac; exec %s "$@"\n' "$real" > "$t/bin/rsync"; before="$(pushed)"; echo 'left there, never scanned' > "$brain/memory/auto/stray.md"
expect "when the copy into the brain fails nothing is committed" "1 $before" "$(mirror) $(pushed)"; rm "$t/bin/rsync" "$brain/memory/auto/stray.md"

# A scan that did not run is not a clean memory: here grep cannot read one file.
echo 'nothing secret here any more' > "$mem/a.md"
printf '#!/bin/sh\nexit 2\n' > "$t/bin/grep"; chmod +x "$t/bin/grep"; before="$(pushed)"
PATH="$t/bin:$PATH" bash "$here/scripts/memory-mirror" "$u" > "$t/out" 2>&1; rc=$?; rm "$t/bin/grep"
expect "a scan that fails stops the mirror" "1 1 $before" "$rc $(grep -c 'scan FAILED' "$t/out") $(pushed)"
printf '#!/bin/sh\necho /mem/leaked.md; exit 2\n' > "$t/bin/grep"; chmod +x "$t/bin/grep"
PATH="$t/bin:$PATH" bash "$here/scripts/memory-mirror" "$u" > "$t/out" 2>&1; rm "$t/bin/grep"
expect "a scan that fails part of the way still names what it found" "1 1" "$(grep -c 'scan FAILED' "$t/out") $(grep -c 'leaked.md' "$t/out")"

# A deleted memory is reported on the night it disappears, not again on every quiet night after it.
rm "$mem/b.md"; echo '- [A](a.md) — x' > "$mem/MEMORY.md"
expect "a deletion fails that night" "1 1" "$(mirror) $(grep -c 'count DROPPED' "$t/out")"
expect "  …and not the next, when nothing changed" "0 0" "$(mirror) $(grep -c 'count DROPPED' "$t/out")"

exit $fail
