#!/usr/bin/env bash
# Fixture tests for scripts/codex-review with a stub in place of the Codex server. Run as any user: tests/codex-review.test.sh
set -uo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"; t="$(mktemp -d)"; fail=0
expect(){ if [ "$2" = "$3" ]; then echo "ok   $1"; else echo "FAIL $1 (expected '$2', got '$3')"; fail=1; fi; }
export HOME="$t/home" CODEX_REVIEW_SOCK="$t/sock" CODEX_LIMIT=2 T="$t"; mkdir -p "$HOME/github/acme-labs/website"; : > "$t/log"; echo ok > "$t/case"
cat > "$t/server.py" <<'S'
import copy, json, os, socket, struct, threading, time
T = os.environ["T"]; srv = socket.socket(socket.AF_UNIX); srv.bind(T + "/sock"); srv.listen(9)
CLAUDE = "From Root-agent (Claude), not from the owner.\n\nhello"
BASE = [{"id": "aa-1", "preview": CLAUDE, "name": "Root-agent · website · one", "updatedAt": 1, "status": {"type": "idle"}},
         {"id": "bb-2", "name": "Method", "updatedAt": 2, "status": {"type": "active", "activeFlags": []}}, {"id": "cc-3", "name": "Method two", "updatedAt": 3},
         {"id": "dd-4", "preview": CLAUDE, "name": "Cos-agent · question · two", "updatedAt": 4, "status": {"type": "active", "activeFlags": []}},
         {"id": "ee-5", "preview": CLAUDE, "name": "✓ Root-agent · question · old", "updatedAt": time.time() - 7.1 * 86400, "status": {"type": "idle"}},
         {"id": "ff-6", "preview": CLAUDE, "name": "✓ Cos-agent · question · recent", "updatedAt": time.time() - 6.9 * 86400, "status": {"type": "idle"}},
         {"id": "ab-7", "preview": "hello", "name": "✓ Root-agent · question · titled by the owner", "updatedAt": 5, "status": {"type": "idle"}}]
CHATS = []; OUT = set()  # a run starts from BASE, with the chats in $t/gone already archived
def serve(c):
    f = c.makefile("rb")
    if not os.path.getsize(T + "/log"):
        CHATS[:] = copy.deepcopy(BASE); OUT.clear(); OUT.update(open(T + "/gone").read().split() if os.path.exists(T + "/gone") else [])
    while f.readline().strip(): pass
    c.sendall(b"HTTP/1.1 101 Switching Protocols\r\n\r\n")
    def send(o, op=129):
        d = o if isinstance(o, bytes) else json.dumps(o).encode(); n = len(d)
        c.sendall(bytes([op]) + (bytes([n]) if n < 126 else b"\x7e" + struct.pack(">H", n) if n < 65536 else b"\x7f" + struct.pack(">Q", n)) + d)
    while h := f.read(2):
        n = h[1] & 127
        if n > 125: n = struct.unpack(">H", f.read(2))[0] if n == 126 else struct.unpack(">Q", f.read(8))[0]
        k = f.read(4); d = bytes(b ^ k[i % 4] for i, b in enumerate(f.read(n)))
        if h[0] & 15 == 10: open(T + "/log", "a").write("pong\n"); continue
        m = json.loads(d); p = m.get("params", {}); case = open(T + "/case").read().strip()
        open(T + "/log", "a").write(json.dumps(m, ensure_ascii=False) + "\n")
        if "id" not in m: continue
        chat = next((x for x in CHATS if x["id"] == p.get("threadId")), CHATS[0]); r = {}
        if m["method"] == "thread/list": r = {"data": [x for x in CHATS if x["id"] not in OUT and p.get("searchTerm", "") in x["name"]]}
        if m["method"] in ("thread/start", "thread/resume", "thread/read"): r = {"thread": chat}
        if m["method"] == "turn/start": r = {"turn": {"id": "t1"}}
        if m["method"] == "thread/turns/list":
            u = lambda x: {"type": "userMessage", "content": [{"type": "text", "text": x}]}
            r = {"data": [{"status": "completed", "items": [u("From Cos-agent (Claude), not from the owner.\n\nfirst")]}], "nextCursor": "n"} if not p.get("cursor") else {
                 "data": [{"status": "completed", "items": [u("second"), {"type": "agentMessage", "phase": "commentary", "text": "reading"},
                                                             {"type": "agentMessage", "phase": "final_answer", "text": "x" * 70000}]}]}
        if m["method"] == "thread/resume" and chat["id"] in OUT: send({"id": m["id"], "error": {"message": "session x is archived. Run `codex unarchive x`"}}); continue
        if case == "hung" and m["method"] == "thread/archive": continue
        if case == "stuck" and m["method"] == "thread/archive": send({"id": m["id"], "error": {"message": "disk full"}}); continue
        if m["method"] in ("thread/archive", "thread/unarchive"):
            if (chat["id"] in OUT) == (m["method"] == "thread/archive"): send({"id": m["id"], "error": {"message": "no rollout found"}}); continue
            OUT.symmetric_difference_update({chat["id"]})
        if m["method"] == "thread/name/set": chat["name"] = p["name"]
        if m["method"] in ("thread/unarchive", "turn/start"): chat["updatedAt"] = time.time()
        if case == "refused" and m["method"] == "thread/start": send({"id": m["id"], "error": {"message": "unknown model"}}); continue
        if case == "odd" and m["method"] == "thread/list": r = {"data": [{"id": "ee-5", "preview": CLAUDE, "name": "✓ Root-agent · x"}]}
        send({"id": m["id"], "result": r})
        if m["method"] != "turn/start" or case == "slow": continue
        if case == "drop": c.shutdown(2); return
        def item(text, thread=chat["id"], phase="final_answer"): send({"method": "item/completed", "params": {"threadId": thread, "turnId": "t1", "item": {"type": "agentMessage", "phase": phase, "text": text}}})
        send(b"hi", 137)
        if case != "blank": item("reading the files", phase="commentary")
        if case not in ("blank", "progress"): item("VERDICT: REVISE")
        item("another chat", "zz-9")
        send({"method": "turn/completed", "params": {"threadId": chat["id"], "turn": {"id": "t1", "status": "failed" if case == "crash" else "completed", "error": {"message": "usage limit"} if case == "crash" else None}}})
while True: threading.Thread(target=serve, args=(srv.accept()[0],), daemon=True).start()
S
python3 "$t/server.py" & server=$!; trap 'kill $server; rm -rf "$t"' EXIT
for _ in $(seq 50); do [ -S "$t/sock" ] && break; sleep 0.1; done
read -r M E < <(sed -nE 's/^MODEL, EFFORT = "([^"]+)", "([^"]+)".*/\1 \2/p' "$here/scripts/codex-review")   # your choice, set there
printf '# Plan X\nplease review\n' > "$t/in"
run(){ echo "$1" > "$t/case"; shift; : > "$t/log"; "$here/scripts/codex-review" "$@" < "$t/in" > "$t/out" 2> "$t/err"; echo $?; }
sent(){ python3 - "$1" "$2" <<'P'
import json, os, sys
for l in open(os.environ["T"] + "/log"):
    if l[0] == "{" and json.loads(l)["method"] == sys.argv[1]: print(json.loads(l)["params"].get(sys.argv[2])); break
P
}
expect "only the last answer of this chat is printed" "0 VERDICT: REVISE" "$(run ok website) $(cat "$t/out")"
expect "with id, title, model and effort" "conversation: aa-1|chat: Root-agent · website · Plan X|model: $M, effort $E|" "$(SUDO_USER=root-agent run ok website >/dev/null; tr '\n' '|' < "$t/err")"
expect "the chat has that title in the app" "Root-agent · website · Plan X" "$(sent thread/name/set name)"
expect "in the repo, with full access" "$HOME/github/acme-labs/website :danger-full-access" "$(sent thread/start cwd) $(sent turn/start permissions)"
expect "model and effort are fixed" "$M $E" "$(sent turn/start model) $(sent turn/start effort)"
expect "the message says who writes" 1 "$(SUDO_USER=root-agent run ok website >/dev/null; sent turn/start input | grep -c 'From Root-agent (Claude), not from the owner.*please review')"
expect "the server's ping is answered" 1 "$(grep -c pong "$t/log")"
expect "a chat is continued, not opened" "0 aa-1 " "$(run ok website aa-1) $(sent thread/resume threadId) $(sent thread/start cwd)"
expect "ask has full access too" "0 :danger-full-access :danger-full-access" "$(run ok ask) $(sent thread/start permissions) $(sent turn/start permissions)"
expect "also in a chat that began otherwise" "0 :danger-full-access :danger-full-access" "$(run ok ask aa-1) $(sent thread/resume permissions) $(sent turn/start permissions)"
expect "a chat where Codex is working gets no message" "3 1 " "$(run ok ask bb-2) $(grep -c 'NO ANSWER.*still working' "$t/err") $(sent turn/start permissions)"
for c in "crash|usage limit" "slow|within 2 seconds" "blank|empty answer" "progress|empty answer" "drop|closed the connection" "refused|unknown model"; do
  expect "'${c%|*}' is no answer, and says why" "3 1 0" "$(run "${c%|*}" website) $(grep -c "NO ANSWER.*${c#*|}" "$t/err") $(wc -l < "$t/out")"
done
run slow website > /dev/null; expect "out of time: Codex is stopped" t1 "$(sent turn/interrupt turnId)"
echo slow > "$t/case"; : > "$t/log"; "$here/scripts/codex-review" website < "$t/in" > "$t/out" 2> "$t/err" & p=$!; sleep 0.7; kill $p; wait $p
expect "stopped from outside: Codex is stopped" "3 t1" "$? $(sent turn/interrupt turnId)"
expect "chats lists them" "0 7" "$(run ok chats) $(wc -l < "$t/out")"
expect "read by title: who said what, over all pages" "0 ## Cos-agent ## Owner ## Codex 1" "$(run ok read "method two") $(grep -o '^## .*' "$t/out" | tr '\n' ' ')$(awk 'length==70000' "$t/out" | wc -l)"
expect "read by id" "0 threadId" "$(run ok read aa-1) $(grep -q thread/read "$t/log" && echo threadId)"
expect "an exact title wins over a longer one" "0 1" "$(run ok read Method) $(grep -c '^# bb-2' "$t/out")"
expect "an unclear title lists the candidates" "2 2" "$(run ok read meth) $(grep -c Method "$t/err")"
expect "an unknown title is said" "2 1" "$(run ok read boh) $(grep -c 'no chat' "$t/err")"
all(){ python3 - "$1" "$2" <<'P'
import json, os, sys
print(*[json.loads(l)["params"].get(sys.argv[2]) for l in open(os.environ["T"] + "/log") if l[0] == "{" and json.loads(l)["method"] == sys.argv[1]], sep="|")
P
}
list(){ grep -oE '"method": "thread/[a-z/]+"' "$t/log" | grep -oE '(name|(un)?archive)' | tr '\n' ' '; }  # what was changed, in order
expect "an answer archives what was closed 7 days ago, and nothing else" "0 ee-5" "$(run ok ask) $(all thread/archive threadId)"
expect "only after the answer" "turn/start thread/archive" "$(grep -oE 'turn/start|thread/archive' "$t/log" | tr '\n' ' ' | sed 's/ $//')"
expect "no answer, no cleanup" "3 " "$(run crash ask) $(all thread/archive threadId)"
expect "reading and listing archive nothing" "0 0 " "$(run ok chats) $(run ok read aa-1) $(all thread/archive threadId)"
expect "a failure there does not touch the answer" "0 VERDICT: REVISE 1" "$(run stuck website) $(cat "$t/out") $(grep -c 'not archived.*disk full' "$t/err")"
expect "nor does a cleanup that hangs" "0 VERDICT: REVISE 1" "$(run hung website) $(cat "$t/out") $(grep -c 'not archived.*within 2 seconds' "$t/err")"
expect "nor does an unexpected reply" "0 VERDICT: REVISE 1" "$(run odd website) $(cat "$t/out") $(grep -c 'closed chats not archived' "$t/err")"
expect "writing to a closed chat takes the mark off" "Cos-agent · question · recent" "$(run ok ask ff-6 > /dev/null; sent thread/name/set name)"
expect "but not off the owner's own" "0 " "$(run ok ask ab-7) $(sent thread/name/set name)"
expect "even one due for the archive, which stays" "Root-agent · question · old name " "$(run ok ask ee-5 > /dev/null; sent thread/name/set name) $(list)"
echo "ff-6 cc-3" > "$t/gone"
expect "writing to an archived chat brings it back, without the mark" "0 ff-6 unarchive name archive " "$(run ok ask ff-6) $(sent thread/unarchive threadId) $(list)"
expect "but not the owner's own" "3 " "$(run ok ask cc-3) $(list)"
expect "close repairs a close stopped half way" "0 ✓ Cos-agent · question · recent archive unarchive name " "$(run ok close ff-6) $(sent thread/name/set name) $(list)"
expect "unarchive takes the mark off" "0 Cos-agent · question · recent unarchive name " "$(run ok unarchive ff-6) $(sent thread/name/set name) $(list)"; rm "$t/gone"
expect "close leaves the chat in the list, marked and dated now" "0 ✓ Root-agent · website · one archive unarchive name " "$(run ok close aa-1) $(sent thread/name/set name) $(list)"
expect "unarchive takes the mark off a chat still in the list" "0 Cos-agent · question · recent" "$(run ok unarchive ff-6) $(sent thread/name/set name)"
expect "a real error is not taken for that" "3 archive " "$(run stuck close aa-1) $(list)"
expect "archive" "0 aa-1 archive " "$(run ok archive aa-1) $(sent thread/archive threadId) $(list)"
for m in close archive unarchive; do
  expect "$m leaves the owner's own alone" "2 1 " "$(run ok $m cc-3) $(grep -c 'no Claude opened' "$t/err") $(list)"
  expect "$m also when its title looks like an agent's" "2 " "$(run ok $m ab-7) $(list)"
  expect "$m waits while Codex is working" "3 " "$(run ok $m dd-4) $(list)"
  for a in "" "--all" "Method" "aa-1 bb-2"; do expect "$m with '$a' is refused" "2 0" "$(run ok $m $a) $(wc -l < "$t/log")"; done
done
mkdir -p "$HOME/github/other/twice" "$HOME/github/acme-labs/twice"
expect "a repo cloned twice is refused" "2 0 1" "$(run ok twice) $(wc -l < "$t/log") $(grep -c "2 clones" "$t/err")"
for a in "" "../x" "a/b" ".hidden" "missing" "--help"; do expect "'$a' is refused" "2 0" "$(run ok "$a") $(wc -l < "$t/log")"; done
for a in "website" "--last" "-c x" "-c" "--"; do expect "ask with '$a' is refused" "2 0" "$(run ok ask "$a") $(wc -l < "$t/log")"; done
expect "ask with two arguments is refused" "2 0" "$(run ok ask aa-1 --all) $(wc -l < "$t/log")"
expect "read with an option is refused" "2 0" "$(run ok read --all) $(wc -l < "$t/log")"
: > "$t/in"; expect "an empty message is not sent" "3 0" "$(run ok ask) $(wc -l < "$t/log")"
exit $fail
