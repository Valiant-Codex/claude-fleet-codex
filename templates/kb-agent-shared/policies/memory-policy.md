---
type: policy
title: Memory Policy
description: Defines canonical durable memory, runtime memory, promotion rules, and archive/superseded behavior for the agent.
tags:
- memory
- governance
- github
- canonical-brain
status: active
timestamp: 2026-12-22T00:00:00Z
---
# Memory Policy

## Purpose

Define how the agent manages durable agent memory across GitHub, ChatGPT, Claude Code, Notion, Drive, and future memory/retrieval layers.

## Core Principle

The agent's own `kb-agent-<role>-<name>` repository is its canonical durable brain; global policies, decisions, and templates live in `kb-agent-shared` (this repo).

Runtime memories and external memory systems are useful working layers, but durable agent knowledge should be distilled into GitHub Markdown/OKF files.

Business knowledge belongs in Notion or another explicit business source of truth, not in any agent repository.

## Memory Layers

| Layer | System | Canonical? | Role |
|---|---|---:|---|
| Conversation context | Current chat/session | No | Immediate interaction state. |
| Runtime memory | ChatGPT memory, Claude Code, future memory tools | No | Continuity, convenience, and recall cache. |
| Source material | Drive, uploads, raw docs, transcripts | No | Raw material to analyze and distill. |
| Business KB | Notion / explicit business source of truth | Domain-specific | Business knowledge, offers, client delivery, CRM/workspace. |
| Canonical agent brain | the agent's own `kb-agent-<role>-<name>` repo | Yes | Agent identity, durable memory, skills, tools. |
| Shared governance | `kb-agent-shared` | Yes | Global policies, cross-agent decisions, templates, conventions. |
| Retrieval indexes | Vector store / graph store / Basic Memory / Mem0 / Cognee / Letta | No by default | Derived search and interface layers unless explicitly promoted by decision. |

## What To Save In Your Agent Repository

Save durable, high-signal knowledge when:

- <OWNER> approves a decision affecting architecture, policy, strategy, or operating model.
- A stable preference or constraint should survive runtime migration.
- A skill or runbook should be reused.
- A tool registry entry governs how the agent should use an integration.
- A historical milestone is important enough to explain future state.
- Existing canonical files are stale or contradicted by current decisions.

Do not save:

- raw transcripts;
- low-signal chat fragments;
- duplicate memory;
- business knowledge, client delivery context, CRM notes, offers, or process docs that belong in Notion;
- unreviewed external claims;
- secrets, credentials, raw private logs, or sensitive client data.

## Memory File Types

- `distilled-memory.md` — standing decisions and closed questions only (see the tier model below).
- `memory/auto/*.md` — machine-owned nightly mirror of the runtime store. **Never hand-edited.**
- `decisions/*.md` — durable architecture/governance decisions.
- `skills/<name>/SKILL.md` — reusable procedures.
- `tools/*.md` — tool registry and permissions.
- `policies/*.md` — global rules.

## Promotion Workflow

1. Identify a candidate memory, decision, skill, runbook, or tool note.
2. Check current files and folder `README.md` maps before creating duplicates.
3. Classify the target: a standing decision (distilled memory), a decision record, a policy, a skill, a tool note, or an archive entry. Anything episodic needs no action — the runtime already recorded it and the nightly mirror already carries it.
4. Draft the smallest coherent update.
5. Ask <OWNER> if the change is ambiguous, sensitive, external, risky, client-related, or broad.
6. Update the target file and the folder `README.md` in the same change when the file list/status changes.
7. Report what changed and what was skipped.

## Archive And Superseded Rules

Use `status: superseded` when a document remains useful historical context but should no longer govern current behavior.

Use `status: archived` when a document should not be loaded operationally except for historical investigation.

The agent must not load `archive/` during normal operation. That includes the runtime store's own
`archive/` (`~/.claude/projects/-home-<agent>/memory/archive/`), where retired episodic memories go:
read there, by `grep`, only when investigating history.

## Runtime Memory Rule

ChatGPT/Claude Code/other runtime memories may help continuity, but they do not override the canonical repositories. When runtime memory and a canonical repository disagree, neither tier wins by default: check the live system (the config, the control plane, the directory as it is now), and fix whichever one it shows is wrong, at its source (`agent-audit`, pass 4).

## Episodic memories close themselves (2026-11-08)

The runtime's `MEMORY.md` index is read only up to its limit (200 lines or about 25 KB); what lies past
it is not loaded. Most of its growth is episodic: a work in progress, a review round. So:

- **Work over the threshold is a work file, not a memory (2026-12-22; threshold 2026-12-23):** more than 5
  things to deliver, or 2 or more with any still open at the end of the day or done while the owner is away. Its plan and state live in
  `work/` of the agent's brain repo, checked by a separate verifier before approval and before closure
  (skill `work-tracking`). In the reference deployment a memory was closed three times with steps unchecked
  and a closing sentence that was not true; nothing read it but its author. A cross-agent handoff is not
  a memory either: it goes through the fleet's handoff channel (the Claude Fleet Codex docs,
  `multi-agent-governance.md`).
- **What is still an episodic memory:** a short-lived fact a later session needs and no work file
  carries — something to delete when a session ends, a measurement due on a date, a question waiting
  for <OWNER>. Write it with its end: it states, in its body, what retires it ("retire when X is live",
  "retire when <OWNER> decides Y").
- **WIP memories already open when you adopt work files stay as they are** until their work ends. They
  are not converted (the reference deployment's choice, 2026-12-22).
- **The session that closes the work retires it, in the same step.** Move the file into the store's
  `archive/` and delete its index line. Moving is required: the nightly `memory-mirror` fails on any
  top-level memory with no index line. First copy into a standing memory anything still true that
  lives only there (a trap, an id, a decision).
- **Never shorten other lines to make room.** When the runtime asks for a shorter index, retire closed
  episodes; cutting the hooks of standing memories is curation, and belongs to `agent-audit`.

## The index lists topics, not memories (2026-11-08)

**The index is recall, not a rule.** Since Claude Code 2.1.348 `MEMORY.md` is no longer presented as
instructions to follow exactly. A rule that must always hold goes in the agent's `CLAUDE.md`, or in a file it
imports; the memory stays as the record of why.

`MEMORY.md` keeps every memory that applies across products or contexts (preferences and lessons, closed
questions, essential facts), traps triggered by an action (no one goes looking before running a
command), and one pointer per topic folder. Only memories specific to one product or context go into a
topic folder: `memory/<topic>/` with an `index.md` listing its memories in the same format; one level
only. Work in progress that a live session is using stays where it is until that session is done. `memory-mirror` fails on any memory listed in no index;
`archive/` is exempt. The runtime writes new memories at the top level; sorting them is `agent-audit`
work. The reference deployment adopted both rules on 2026-11-08, when its index had reached the runtime limit.

## Two-Tier Durable Memory

In practice durable memory has two tiers, and the distinction matters for portability:

- **`memory/auto/` — machine-owned, and the tier that carries the weight.** `memory-mirror` rsyncs the
  runtime's own auto-memory here nightly and commits it, so the fast tier survives a re-provision. It is
  a **byte-identical copy**: no transformation, which is exactly what makes restoring it trivial. Do not
  hand-edit it — the next mirror overwrites your edit. To correct something here, correct the runtime
  memory it is copied from.
- **`distilled-memory.md` — hand-curated, and deliberately narrow.** It holds **standing decisions and
  closed questions**: the things a fresh session would otherwise cheerfully re-litigate. It is *not* a
  summary of `auto/`. A fact that appears in both may go from here only after the duplicate is proven —
  both hits cited, the runtime store checked as well as `auto/` — and never where this tier holds the
  reasoning or a later correction (`agent-audit`, pass 4). The literal "delete it from here" that stood
  here caused two over-trims in the reference deployment (2026-08-07, 2026-08-18).

The two answer different questions. `auto/` is *what the runtime happened to record* — complete, unranked,
and refreshed for free. `distilled-memory.md` is *what was settled* — ranked, and only as fresh as its last
curation. **Mirroring is automatic; distilling is not**, which is the asymmetry that bites: left alone, the
curated tier silently falls months behind the one nobody has to maintain. So keep the curated tier small
enough that reviewing it is cheap, and refresh it in `agent-audit` with <OWNER> in the loop. When the two
disagree, the live system decides which is wrong — not the tier you happen to be reading.

**On `episodic/`** (dropped 2026-08-07): a third tier of dated incident notes was specified from
2026-06-27, instantiated by exactly one agent, and abandoned after four weeks — no automation ever wrote
it, and nothing new was added for the last 17 days it existed, while five repos went on referencing it and
one described a directory that had never been created. Durable incidents belong in `auto/` (the runtime
records them by itself) or, when they change how the fleet operates, in `decisions/`. A tier nobody writes
is not a tier; it is a claim.

## Future Memory Tools

Basic Memory, Mem0/OpenMemory, Cognee, Letta, vector stores, graph stores, or similar systems may be evaluated as interface/retrieval layers.

They do not replace the canonical repositories unless <OWNER> approves a new decision record.
