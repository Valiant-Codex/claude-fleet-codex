#!/usr/bin/env bash
# Fixture tests for memory-mirror's post-mirror assertions (`memory-mirror --check-dir <dir>`):
# reachability and the memory count. Run as any user: tests/memory-mirror-reach.test.sh
#
# The memory store gained topic folders on 2026-11-08 (shared/decisions/
# 2026-11-08-memory-index-topic-folders.md): MEMORY.md points at <folder>/index.md, and each folder's
# index.md lists its memories. Each case below that should FAIL is proven to fail; a suite of healthy
# cases alone would pass against a check that never fires.
set -uo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
mm="$here/scripts/memory-mirror"
t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT
fail=0
ok(){ echo "ok   $1"; }; bad(){ echo "FAIL $1"; fail=1; }
check(){ "$mm" --check-dir "$1" >"$t/out" 2>&1; }
count(){ "$mm" --count-dir "$1" 2>/dev/null; }

healthy(){ # $1 = dir
  rm -rf "$1"; mkdir -p "$1/n8n" "$1/archive"
  printf -- '- [A](a.md) — x\n- [n8n](n8n/index.md) — everything n8n\n' > "$1/MEMORY.md"
  echo a > "$1/a.md"
  printf -- '- [B](b.md) — y\n' > "$1/n8n/index.md"; echo b > "$1/n8n/b.md"
  echo old > "$1/archive/old.md"     # retired: no index line anywhere, by design
}

m="$t/m"
healthy "$m"
check "$m" && [ ! -s "$t/out" ] && ok "healthy store with a folder and archive/ -> clean" || bad "healthy: $(cat "$t/out")"

healthy "$m"; echo c > "$m/c.md"
check "$m"; [ $? -ne 0 ] && grep -qx 'c.md' "$t/out" && ok "top-level orphan -> named" || bad "top orphan: $(cat "$t/out")"

healthy "$m"; echo d > "$m/n8n/d.md"
check "$m"; [ $? -ne 0 ] && grep -qx 'n8n/d.md' "$t/out" && ok "folder orphan (not in its index.md) -> named" || bad "folder orphan: $(cat "$t/out")"

healthy "$m"; printf -- '- [A](a.md) — x\n' > "$m/MEMORY.md"
check "$m"; [ $? -ne 0 ] && grep -qx 'n8n/index.md' "$t/out" && ok "folder with no pointer in MEMORY.md -> named" || bad "no pointer: $(cat "$t/out")"

healthy "$m"; rm "$m/n8n/index.md"
check "$m"; [ $? -ne 0 ] && grep -q '^n8n/ (no index.md)' "$t/out" && ok "folder with no index.md -> named" || bad "no index: $(cat "$t/out")"

healthy "$m"; mkdir -p "$m/n8n/deep"; echo e > "$m/n8n/deep/e.md"
check "$m"; [ $? -ne 0 ] && grep -q 'nested folder' "$t/out" && ok "second-level folder -> refused" || bad "nested: $(cat "$t/out")"

healthy "$m"; rm "$m/MEMORY.md"
check "$m"; [ $? -ne 0 ] && grep -qx 'MEMORY.md' "$t/out" && ok "no MEMORY.md -> named" || bad "no index: $(cat "$t/out")"

# The count: moving a memory between top level, a folder and archive/ keeps it; deleting lowers it.
healthy "$m"; n0="$(count "$m")"
[ "$n0" = 3 ] && ok "count = 3 (a, n8n/b, archive/old; indexes excluded)" || bad "count was '$n0'"
mv "$m/a.md" "$m/archive/a.md"
[ "$(count "$m")" = "$n0" ] && ok "retiring to archive/ keeps the count" || bad "archive move changed count to $(count "$m")"
mv "$m/archive/a.md" "$m/n8n/a.md"
[ "$(count "$m")" = "$n0" ] && ok "moving into a folder keeps the count" || bad "folder move changed count to $(count "$m")"
rm "$m/n8n/a.md"
[ "$(count "$m")" -lt "$n0" ] && ok "a real deletion lowers the count" || bad "deletion did not lower count"
rm -rf "$m"; mkdir -p "$m"
[ "$(count "$m")" = 0 ] && ok "empty store counts 0 (one line, no error text)" || bad "empty count '$(count "$m")'"

exit $fail
