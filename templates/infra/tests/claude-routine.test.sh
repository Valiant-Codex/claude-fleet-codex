#!/usr/bin/env bash
# Fixture tests for bin/claude-routine. Oracle: the contract is the header of bin/claude-routine; REQ-n labels are requirement ids from the
# reference deployment's spec, kept as case labels. Every refusal case is paired with an acceptance case, so a verb that
# refuses everything fails the suite as surely as one that accepts everything.
set -uo pipefail
verb="$(cd "$(dirname "$0")/.." && pwd)/bin/claude-routine"
t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT
me="$(id -un)"; other="fixture-other"
fail=0
ok()   { echo "ok   $1"; }
bad()  { echo "FAIL $1"; fail=1; }
check() { if eval "$2"; then ok "$1"; else bad "$1 ($3)"; fi; }

# Layout: two agent homes, each with exactly one brain repo; a roster; a state dir owned by us
# (the verb treats the state dir's owner as "root", so production root == tests' own uid).
setup() {
  rm -rf "$t"/*; mkdir -p "$t/home/$me/github/acme-labs/kb-agent-ops-$me/routines" \
    "$t/home/$other/github/acme-labs/kb-agent-cos-$other/routines" "$t/state" "$t/units"
  printf '# roster\n%s\n%s\n' "$me" "$other" > "$t/roster"; : > "$t/dormant"
}
R() { CR_HOME_ROOT="$t/home" CR_STATE="$t/state" CR_ROSTER="$t/roster" CR_DORMANT="$t/dormant" \
      CR_UNIT_DIR="$t/units" "$verb" "$@"; }
mine() { echo "$t/home/$me/github/acme-labs/kb-agent-ops-$me/routines"; }
good_def() { # file [extra frontmatter lines]
  cat > "$1" <<EOF
---
type: routine
title: Evening probe
description: A fixture routine.
tags:
- routine
status: active
timestamp: 2026-11-26T00:00:00Z
schedule: "*-*-* 20:30:00 UTC"
model: claude-haiku-5-5
tools: []
mcp_tools:
- mcp__workspace-mcp__list_tasks
max_turns: 10
max_budget_usd: 0.5
timeout_minutes: 15
${2:-}
---
Do the thing. Report what you did.
EOF
}
state_of() { R list --json | jq -r --arg a "$1" --arg n "$2" '.agents[]|select(.agent==$a)|.routines[]|select(.name==$n)|.state'; }
err_of()   { R list --json | jq -r --arg a "$1" --arg n "$2" '.agents[]|select(.agent==$a)|.routines[]|select(.name==$n)|.error // ""'; }

# --- REQ-1 / REQ-2: list reads every agent's routines -----------------------------------------
setup; good_def "$(mine)/evening.md"; good_def "$t/home/$other/github/acme-labs/kb-agent-cos-$other/routines/sync.md"
out="$(R list --json)"
check "REQ-1 list is JSON with both agents" \
  "jq -e '[.agents[].agent]|sort==([\"$me\",\"$other\"]|sort)' <<<\"\$out\" >/dev/null" "$out"
check "REQ-2 a valid definition is listed as draft" '[ "$(state_of "$me" evening)" = draft ]' "$(state_of "$me" evening)"
check "REQ-2 the definition's fields are exposed" \
  "jq -e '.agents[]|select(.agent==\"$me\")|.routines[0].definition.mcp_tools==[\"mcp__workspace-mcp__list_tasks\"] and .routines[0].definition.prompt==\"Do the thing. Report what you did.\"' <<<\"\$out\" >/dev/null" "$out"
check "REQ-3 sha256 is of the file's bytes" \
  "[ \"\$(jq -r '.agents[]|select(.agent==\"$me\")|.routines[0].sha256' <<<\"\$out\")\" = \"\$(sha256sum \"$(mine)/evening.md\"|cut -d' ' -f1)\" ]" "$out"

# --- REQ-2: malformed definitions are unreadable, with the reason, and never crash the list ----
setup
good_def "$(mine)/bash.md";        sed -i 's/^tools: \[\]/tools: [Bash]/' "$(mine)/bash.md"
good_def "$(mine)/wild.md";        sed -i 's/list_tasks/*/' "$(mine)/wild.md"
good_def "$(mine)/unknown.md"      "allow_everything: true"
good_def "$(mine)/badcal.md";      sed -i 's/^schedule: .*/schedule: "every evening"/' "$(mine)/badcal.md"
good_def "$(mine)/dash.md";        sed -i 's/^model: .*/model: --dangerously-skip-permissions/' "$(mine)/dash.md"
good_def "$(mine)/turns.md";       sed -i 's/^max_turns: .*/max_turns: 100000/' "$(mine)/turns.md"
good_def "$(mine)/type.md";        sed -i 's/^type: routine/type: reference/' "$(mine)/type.md"
printf -- '---\ntype: routine\n---\n' > "$(mine)/empty.md"
printf 'no frontmatter at all\n' > "$(mine)/nofm.md"
printf -- '---\n: : [\n---\nx\n' > "$(mine)/yaml.md"
good_def "$(mine)/Bad_Name.md"
good_def "$(mine)/fine.md"
for n in bash wild unknown badcal dash turns type empty nofm yaml Bad_Name; do
  s="$(state_of "$me" "$n")"; e="$(err_of "$me" "$n")"
  check "REQ-2 $n.md is unreadable with a reason" '[ "$s" = unreadable ] && [ -n "$e" ]' "state=$s error=$e"
done
check "REQ-2 a valid file next to broken ones is still draft" '[ "$(state_of "$me" fine)" = draft ]' "$(state_of "$me" fine)"
check "REQ-2 Bash refusal names Bash" '[[ "$(err_of "$me" bash)" == *Bash* ]]' "$(err_of "$me" bash)"

# --- Reads never follow a symlink out of the repo (reads inside agent homes) ---------------------
setup; good_def "$t/outside"; sed -i 's/Do the thing./secret-bytes/' "$t/outside"; ln -s "$t/outside" "$(mine)/link.md"
out="$(R list --json)"
check "symlinked definition is unreadable" '[ "$(state_of "$me" link)" = unreadable ]' "$(state_of "$me" link)"
check "symlink target content never appears" '! grep -q secret-bytes <<<"$out"' "$out"
setup; rmdir "$(mine)"; mkdir -p "$t/elsewhere"; good_def "$t/elsewhere/x.md"; ln -s "$t/elsewhere" "$(mine)"
check "symlinked routines/ dir is refused" \
  "R list --json | jq -e '.agents[]|select(.agent==\"$me\")|.error != null and (.routines|length)==0' >/dev/null" "$(R list --json)"

# --- Repo discovery: exactly one kb-agent-*-<agent>, else an error for that agent only --------
setup; mkdir -p "$t/home/$me/github/acme-labs/kb-agent-evil-$me/routines"; good_def "$t/home/$other/github/acme-labs/kb-agent-cos-$other/routines/sync.md"
out="$(R list --json)"
check "two candidate repos: that agent errors" "jq -e '.agents[]|select(.agent==\"$me\")|.error|test(\"multiple\")' <<<\"\$out\" >/dev/null" "$out"
check "two candidate repos: the other agent still lists" '[ "$(state_of "$other" sync)" = draft ]' "$out"
setup; mkdir -p "$t/home/$me/github/other-org/kb-agent-ops-$me/routines"
check "two candidate repos in two orgs: that agent errors" \
  "R list --json | jq -e '.agents[]|select(.agent==\"$me\")|.error|test(\"multiple\")' >/dev/null" "$(R list --json)"
setup; good_def "$(mine)/evening.md"; touch "$t/home/$me/github/not-an-org"
check "a plain file under github/ is not an org: still lists" '[ "$(state_of "$me" evening)" = draft ]' "$(R list --json)"
setup; rm -rf "$(mine)"
check "no routines/ dir: empty list, no error" \
  "R list --json | jq -e '.agents[]|select(.agent==\"$me\")|.error==null and (.routines|length)==0' >/dev/null" "$(R list --json)"

# --- Dormant agents are listed as dormant, never as runnable ----------------------------------
setup; echo "$other" > "$t/dormant"; good_def "$t/home/$other/github/acme-labs/kb-agent-cos-$other/routines/sync.md"
check "dormant agent is flagged" "R list --json | jq -e '.agents[]|select(.agent==\"$other\")|.dormant==true' >/dev/null" "$(R list --json)"

# --- show ---------------------------------------------------------------------------------------
setup; good_def "$(mine)/evening.md"
check "REQ-1 show returns one routine" "R show '$me' evening --json | jq -e '.name==\"evening\" and .state==\"draft\"' >/dev/null" "$(R show "$me" evening --json 2>&1)"
check "REQ-1 show of an unknown routine fails" '! R show "$me" nope --json >/dev/null 2>&1' "accepted"
check "REQ-1 show refuses a path-like name" '! R show "$me" ../../etc/passwd --json >/dev/null 2>&1' "accepted"
check "REQ-1 show refuses an agent not in the roster" '! R show root evening --json >/dev/null 2>&1' "accepted"

[ "$fail" = 0 ] && echo "ALL OK" || echo "SOME FAILED"
exit "$fail"
