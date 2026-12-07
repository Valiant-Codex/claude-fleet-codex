#!/usr/bin/env bash
# Fixture tests for the leftovers report of `claude-topic stop|remove` (ghost-topic incident
# 2026-12-07): a process of another user started inside a topic survives the stop and keeps the unit
# loaded, so `remove` must not say "Gone for good" then. The fake systemctl hands out a ControlGroup
# that points into a fake cgroup root (CT_CGROUP_ROOT). The report may never change the exit code
# nor stop the registry change it follows.
set -uo pipefail
ct="${CT:-$(cd "$(dirname "$0")/.." && pwd)/bin/claude-topic}"   # CT= to run against another copy
t="$(mktemp -d)"
fail=0
expect() {  # name want got
  if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1 (expected '$2', got '$3')"; fail=1; fi; }

key=cttest
A=11111111-2222-3333-4444-555555555555
home="$t/home"; repo="$home/github/acme-labs/kb-agent-test-$(id -un)"
cgroot="$t/cgroup"; cgpath="/app.slice/app-claude\\x2dtopic.slice/claude-topic@$key.service"
mkdir -p "$repo/deploy" "$home/.config/agent" "$home/.claude/sessions" "$t/bin"
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t

# A real process to stand in for another user's dev server: ps must be able to name it.
(exec -a leftover-fake sleep 300) </dev/null >/dev/null 2>&1 & left=$!
trap 'kill $left 2>/dev/null; chmod -R u+w "$t" 2>/dev/null; rm -rf "$t"' EXIT

cat > "$t/bin/systemctl" <<EOF
#!/usr/bin/env bash
[ "\$1" = --user ] && shift
case "\$1" in
  show-environment) exit 0 ;;
  is-active)  echo active ;;
  is-enabled) echo enabled ;;
  list-units) echo "claude-topic@$key.service loaded active running x" ;;
  show)       case "\$*" in
                *ControlGroup*) [ -f "$t/show_fails" ] && exit 1; cat "$t/cg" ;;
                *)              echo 0 ;;   # MainPID: no live claude process to look up
              esac ;;
  stop|disable) echo "\$1" >> "$t/calls" ;;
  *)          exit 0 ;;
esac
EOF
chmod +x "$t/bin/systemctl"

reset() {  # a registered, running topic whose cgroup holds <pids...> after the stop
  chmod -R u+w "$t" 2>/dev/null
  rm -rf "$repo/.git" "$cgroot" "$t/calls" "$t/show_fails"
  printf '%s\tTest Topic\n' "$key" > "$repo/deploy/topics.tsv"
  git -C "$repo" init -q && git -C "$repo" add deploy/topics.tsv && git -C "$repo" commit -qm init
  printf '%s\t%s\n' "$key" "$A" > "$home/.config/agent/topics.state"
  : > "$home/.config/agent/topics.rotated"
  printf '%s\n' "$cgpath" > "$t/cg"
  mkdir -p "$cgroot$cgpath"
  if [ $# -gt 0 ]; then printf '%s\n' "$@" > "$cgroot$cgpath/cgroup.procs"; else : > "$cgroot$cgpath/cgroup.procs"; fi
}
run()   { HOME="$home" PATH="$t/bin:$PATH" CT_CGROUP_ROOT="$cgroot" "$ct" "$@" > "$t/out" 2> "$t/err"; echo $?; }
reg()   { cut -f1 "$repo/deploy/topics.tsv" | paste -sd, -; }
has()   { grep -cF -- "$1" "$t/$2" || true; }   # has <text> out|err -> count of matching lines

# --- (a) clean: empty cgroup, and cgroup gone ------------------------------------------------------
reset
expect "(a) remove, empty cgroup: exit 0"           "0"    "$(run remove "$key")"
expect "  …Gone for good"                           "1"    "$(has "Gone for good" out)"
expect "  …no note"                                 "0"    "$(has "note:" out)"
expect "  …registry cleared"                        ""     "$(reg)"
reset; rm -rf "$cgroot$cgpath"
expect "(a) remove, cgroup dir gone: exit 0"        "0"    "$(run remove "$key")"
expect "  …Gone for good"                           "1"    "$(has "Gone for good" out)"
expect "  …no note"                                 "0"    "$(has "note:" out)"
reset; : > "$t/cg"
expect "(a) remove, unit holds no cgroup: exit 0"   "0"    "$(run remove "$key")"
expect "  …Gone for good"                           "1"    "$(has "Gone for good" out)"

# --- (b) a process still holds the unit -----------------------------------------------------------
reset "$left"
expect "(b) remove with a leftover: exit 0"         "0"    "$(run remove "$key")"
expect "  …NOT Gone for good"                       "0"    "$(has "Gone for good" out)"
expect "  …stdout note names the pid"               "1"    "$(grep -c "^note: 1 process.*pids $left) still hold claude-topic@$key.service" "$t/out")"
expect "  …stdout note names its user"              "1"    "$(has "user $(id -un)," out)"
expect "  …ps details on stderr"                    "1"    "$(grep -c "^ *$left .*leftover-fake" "$t/err")"
expect "  …never points at remove"                  "0"    "$(cat "$t/out" "$t/err" | grep -c "remove $key")"
expect "  …registry cleared"                        ""     "$(reg)"
expect "  …and that is committed"                   "[topic] remove $key" "$(git -C "$repo" log -1 --format=%s)"
expect "  …leftover left alone"                     "yes"  "$(kill -0 "$left" 2>/dev/null && echo yes)"

# --- (c) cgroup.procs unreadable -------------------------------------------------------------------
reset "$left"; chmod 000 "$cgroot$cgpath/cgroup.procs"
expect "(c) unreadable cgroup.procs: exit 0"        "0"    "$(run remove "$key")"
expect "  …could not check"                         "1"    "$(has "could not check" out)"
expect "  …NOT Gone for good"                       "0"    "$(has "Gone for good" out)"
expect "  …registry cleared"                        ""     "$(reg)"

# --- (d) systemd gives garbage, or fails ----------------------------------------------------------
reset "$left"; echo "garbage" > "$t/cg"
expect "(d) ControlGroup not a path: exit 0"        "0"    "$(run remove "$key")"
expect "  …could not check"                         "1"    "$(has "could not check" out)"
expect "  …NOT Gone for good"                       "0"    "$(has "Gone for good" out)"
expect "  …registry cleared"                        ""     "$(reg)"
reset "$left"; echo "/../../etc" > "$t/cg"
expect "(d) ControlGroup with '..': exit 0"         "0"    "$(run remove "$key")"
expect "  …could not check"                         "1"    "$(has "could not check" out)"
reset "$left"; touch "$t/show_fails"
expect "(d) systemctl show fails: exit 0"           "0"    "$(run remove "$key")"
expect "  …could not check"                         "1"    "$(has "could not check" out)"
expect "  …registry cleared"                        ""     "$(reg)"

# --- (e) stop reports it too -----------------------------------------------------------------------
reset "$left"
expect "(e) stop with a leftover: exit 0"           "0"    "$(run stop "$key")"
expect "  …stopped line still printed"              "1"    "$(has "stopped and disabled '$key'" out)"
expect "  …stdout note names the pid"               "1"    "$(has "pids $left)" out)"
expect "  …the unit was disabled"                   "1"    "$(has disable calls)"
reset
expect "(e) clean stop: exit 0"                     "0"    "$(run stop "$key")"
expect "  …no note"                                 "0"    "$(has "note:" out)"

# --- archive reaches remove: the cgroup is read before archive's own stop ------------------------
reset "$left"
proj="$home/.claude/projects/-x"; mkdir -p "$proj"; printf '{}\n' > "$proj/$A.jsonl"
rm -rf "$home/.config/agent/archive"
expect "archive with a leftover: exit 0"            "0"    "$(run archive "$key")"
expect "  …stdout note names the pid"               "1"    "$(has "pids $left)" out)"
expect "  …NOT Gone for good"                       "0"    "$(has "Gone for good" out)"
rm -rf "$proj" "$home/.config/agent/archive"

exit "$fail"
