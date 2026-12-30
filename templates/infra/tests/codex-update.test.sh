#!/usr/bin/env bash
# Fixture tests for scripts/codex-update: which version it takes, and what leaves the current one in place.
# Run as any user: tests/codex-update.test.sh. Tags are a local repo, releases are local files.
set -uo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"; t="$(mktemp -d)"; trap 'rm -rf "$t"' EXIT; fail=0
expect(){ if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1 (expected '$2', got '$3')"; fail=1; fi; }
P=codex-package-$(uname -m)-unknown-linux-musl.tar.gz
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@x.invalid GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@x.invalid
mkdir -p "$t/bin" "$t/dl" "$t/root/1.0.0/bin" "$t/root/0.9.0/bin"; ln -s 1.0.0 "$t/root/current"
git init -q "$t/git"; git -C "$t/git" commit -q --allow-empty -m x
cat > "$t/bin/curl" <<S
#!/usr/bin/env bash
while [ \$# -gt 0 ]; do case "\$1" in -o) o="\$2"; shift ;; http*) u="\$1" ;; esac; shift; done
[ -e "$t/offline" ] && exit 6
cp "$t/dl/\$(basename "\$(dirname "\$u")")-\$(basename "\$u")" "\$o"
S
chmod +x "$t/bin/curl"
# codex-remote is on while $t/remote exists; its restart fails while $t/stuck exists
cat > "$t/bin/systemctl" <<S
#!/usr/bin/env bash
case "\$1" in is-active) [ -e "$t/remote" ] ;; restart) echo "\$2" >> "$t/restarts"; [ ! -e "$t/stuck" ] ;; esac
S
chmod +x "$t/bin/systemctl"; : > "$t/restarts"
# rel <version> <days old> [prerelease]
rel(){ git -C "$t/git" tag -f "rust-v$1" >/dev/null
  printf '{"published_at":"%s","prerelease":%s,"draft":false}' "$(date -u -d "-$2 days" +%Y-%m-%dT%H:%M:%SZ)" "${3:-false}" > "$t/dl/tags-rust-v$1"
  rm -rf "$t/p"; mkdir -p "$t/p/bin"; printf '#!/bin/sh\necho codex-cli %s\n' "${V:-$1}" > "$t/p/bin/codex"; chmod +x "$t/p/bin/codex"
  tar -czf "$t/dl/rust-v$1-$P" -C "$t/p" bin; echo "$(sha256sum < "$t/dl/rust-v$1-$P" | cut -d' ' -f1)  $P" > "$t/dl/rust-v$1-codex-package_SHA256SUMS"; }
run(){ PATH="$t/bin:$PATH" CODEX_ROOT="$t/root" CODEX_GIT="${G:-$t/git}" CODEX_API=http://x/tags CODEX_DL=http://x/dl bash "$here/scripts/codex-update" > "$t/out" 2>&1; echo $?; }
cur(){ readlink "$t/root/current"; }; said(){ grep -c "$1" "$t/out"; }

rel 0.9.0 60; rel 1.0.0 30; rel 1.1.0 2; git -C "$t/git" tag rust-v1.2.0-alpha.1
expect "a release younger than 3 days waits" "0 1.0.0 1" "$(run) $(cur) $(said 'is current')"
rel 1.1.0 9 true
expect "a prerelease is never taken" "0 1.0.0 1" "$(run) $(cur) $(said 'is current')"
V=broken rel 1.1.0 4
expect "one that does not start keeps the old version" "1 1.0.0 1" "$(run) $(cur) $(said 'does not start')"
expect "and leaves nothing behind" 0 "$(ls -A "$t/root" | grep -cE '^\.new|^1\.1\.0')"
rel 1.1.0 4; s="$t/dl/rust-v1.1.0-codex-package_SHA256SUMS"; cp "$s" "$t/sums"; echo "$(printf 0%.0s {1..64})  $P" > "$s"
expect "a wrong checksum keeps the old version" "1 1.0.0 1" "$(run) $(cur) $(said 'does not match')"
: > "$s"; expect "a missing checksum keeps the old version" "1 1.0.0 1" "$(run) $(cur) $(said 'does not match')"; cp "$t/sums" "$s"
touch "$t/offline"; expect "no network is a failure, not a silent pass" "1 1.0.0 1" "$(run) $(cur) $(said 'cannot read release')"; rm "$t/offline"
expect "no tags is a failure" "1 1.0.0 1" "$(G="$t/none" run) $(cur) $(said 'list of versions')"
touch "$t/offline" "$t/remote"; run >/dev/null; expect "no update, no restart" 0 "$(wc -l < "$t/restarts")"; rm "$t/offline" "$t/remote"
expect "a good release is taken" "0 1.1.0" "$(run) $(cur)"
expect "codex-remote off stays off" 0 "$(wc -l < "$t/restarts")"
touch "$t/remote"
expect "the previous one stays, older ones go" "1.0.0 1.1.0" "$(ls "$t/root" | grep -v current | xargs)"
rel 1.2.0 9; rel 1.10.0 5
expect "versions compare as numbers" "0 1.10.0" "$(run) $(cur)"
expect "codex-remote on gets the new version" codex-remote.service "$(cat "$t/restarts")"
run >/dev/null; expect "already current: not restarted again" 1 "$(wc -l < "$t/restarts")"
rel 1.11.0 5; touch "$t/stuck"
expect "a failed restart is a failure" "1 1.11.0 1" "$(run) $(cur) $(said 'did not restart')"
exit $fail
