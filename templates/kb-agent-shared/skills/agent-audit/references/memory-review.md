---
type: reference
title: Agent Audit — full review of the runtime memory store
description: The procedure for pass 4's store review — measure, classify every memory, protect live work, copy unique facts before archiving, an advisor on the plan, the owner sees the list, apply with a backup, verify reachability and recall. First run 2026-11-08 on both agents.
tags:
- reference
- agent-audit
- memory
status: active
timestamp: 2026-12-22T00:00:00Z
---
# Full review of the runtime memory store

Loaded from `agent-audit` pass 4. The shape it keeps is in
`policies/memory-policy.md` ("The index lists topics, not memories"): `MEMORY.md` keeps cross-product memories,
preferences and lessons, closed questions and action-triggered traps, plus one pointer per topic folder;
only memories specific to one product or context live in `memory/<topic>/` with an `index.md`.

**Who can run what.** An agent reviewing its own store, unprivileged, can do §1-4 and the
`memory-mirror --check-dir` / `--count-dir` checks as-is (`/usr/local/bin/memory-mirror`, mode 755).
Steps marked **(privileged agent)** need root or another agent's user: running the mirror, and anything on
another agent's store.

First run in the reference deployment, 2026-11-08: the privileged agent's index went from 23,542 B /
155 lines to 10,940 B / 72, the other agent's from 15,498 B / 78 to 10,256 B / 55. Count unchanged and
`--check-dir` clean on both; one recall probe each found the folder memory. Two advisor passes changed
the plan materially (rules stayed in the index; seven "closed" memories held facts found nowhere else),
and the owner changed it twice more (live work untouched; general memories out of folders).

## 1. Measure

- Index: bytes and lines against the runtime limit (200 lines / 25 KB).
- Growth: size of `memory/auto/MEMORY.md` over `git log` in the brain repo, and what the added lines
  are (`git diff <date>..HEAD -- memory/auto/MEMORY.md`): episodic, or standing lessons?
- Live work: the agent's topics (read `~/.config/agent/topics.state`) and, for each session, the
  newest internal `timestamp` in its `.jsonl` — not the file mtime, which is not activity. The first
  real user message is the first record that is not a caveat, a `command-name` or a `tool_result`;
  `head -3` does not find it; memories changed in the last ~5 days; memories with a dated pending action. Age comes from
  the frontmatter `modified` where it exists (113 of 192 files on 2026-11-08) and from mtime where it
  does not — say which.

## 2. Classify every memory

A sub-agent may do the reading, with a read-only brief. **(privileged agent)** For another agent's store it reads
only as that user, in the `fleet-brain-change` shape. One bucket per memory, with evidence:

| bucket | means |
|---|---|
| KEEP | stays as its own index line: a preference or lesson (a rule that must hold goes in `CLAUDE.md` too), a closed question a session might re-propose, a fact every session needs, anything that applies across products |
| TRAP | stays as its own line: triggered by an action, where no one looks anything up first |
| ACTIVE | a live session is using it, it changed in the last few days, or it carries a dated action: **do not touch**. A dated action is ACTIVE only until its date passes; then it is RETIRE or UPDATE under the closure rule (`policies/memory-policy.md`) |
| FOLDER:&lt;topic&gt; | specific to one product or context, where ~4 or more share it; with fewer, it stays in the index |
| RETIRE | closed work: cite the done/withdrawn/superseded marker as `file:line` |
| UPDATE | the index line or the body contradicts the file or the live system: fix at the source, dated, with the memory tooling (not a raw shell edit, which leaves `modified` behind) |

Also list duplicates, broken links, and every place that cites a memory by name or path: links inside
memory bodies (`](x.md)`), `distilled-memory.md`, `CLAUDE.md`, the skills, `shared/decisions/`. Find them by reading and `grep`: a deterministic wikilink lint was measured and declined in the reference deployment (2026-09-03: 52 wikilinks, one hit, a false positive) — do not build one.

## 3. Before anything leaves the index

- **Unique facts.** For each RETIRE, look for every still-true fact it holds (an id, a trap, a "do not
  do X") in the other memories, the brain repo, `shared/` and the product repo. A fact counts as found
  only with the `file:line` that holds it (the grep-and-cite rule of pass 4); no citation means it is
  unique. Copy unique facts into a standing memory first, or send the file to its folder instead of
  `archive/`.
- **Check the evidence yourself.** Open the cited line of every RETIRE. The classification is a
  sub-agent's summary: data, not a finding.
- **Advisor on the plan**, fresh agent, given the plan file and these rules, never the conversation.

## 4. Show the owner, then apply

Show the list grouped as: what stays, what goes into which folder, what goes to `archive/` and what
was copied first, what is not touched and why. Apply only on his go.

- **Quiet the store.** Every live session holds the old index with top-level paths, not just the ACTIVE
  ones. Apply when the agent's topics are idle (`topics.state`, the newest `timestamp` inside each `.jsonl`) and say which were
  live. A session that later recreates a moved file at the top level shows up as a `--check-dir`
  failure: run it again the next morning.
- **Back up** the store first: a tarball in the session scratchpad, mode 600.
- **Re-check right before writing:** diff `MEMORY.md` against the backup; if it changed, stop and redo
  the plan for the new lines.
- **Move with `mv`** (it keeps mtime, which the next audit's ACTIVE test reads), from a script that
  carries each index line unchanged into the folder's `index.md`; write the pointer lines with the
  topic's trigger words (recall matches on the line); drop duplicates.
- **(privileged agent)** Another agent's store: move as that user (`sudo -u <U>`, `fleet-brain-change` shape) so
  the files stay theirs.

## 5. Verify

- `memory-mirror --check-dir <store>` clean and `--count-dir` unchanged, or every difference explained.
  This proves every file survived and is listed somewhere; it does not prove the facts survived, which
  is what §3 is for.
- **If any check fails:** restore the tarball, run `--check-dir` again, and report.
- **Mirror. (privileged agent)** `sudo memory-mirror <agent>`: it scans for secrets before staging and commits
  `[mirror]`. Anyone else waits for the nightly run. Never rsync into `memory/auto/` by hand: it is
  machine-owned.
- **Citations.** After the mirror has landed, fix every citation of a moved file (§2's list) in one
  `[audit]` commit per repo.
- **Recall probe**, one per new folder:
  - Run as the agent, with the working directory set to its home, or the probe loads another project's
    store.
  - Use a fresh headless session: `claude -p … --allowedTools Read --output-format stream-json
    --verbose`, planning only.
  - Give it a task from the folder's topic that names neither the folder nor the file.
  - Judge by the Read calls in the stream, not by the final answer. A local allowlist may still let it
    grep, which would bypass the pointer, so check what it actually called.
  - Each probe costs subscription quota.
  - **On a miss:** rewrite the pointer's trigger words and probe again. After a second miss, move the
    memory back to the index. A miss is usually the pointer, not the memory.

## 6. Close the loop

Anything deferred becomes a row in a work file when it is work (`work-tracking`), or one episodic memory
that states what retires it when it is a fact to carry (a check due on a date, a question for <OWNER>);
the session that finishes it retires it (`policies/memory-policy.md`).
