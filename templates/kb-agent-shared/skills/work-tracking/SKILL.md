---
name: work-tracking
description: Keep the plan and the state of any larger or suspended piece of work in one work file in your own brain repo (`work/`), have a separate fresh agent check the plan before the owner approves it, and check every row against the real state before you say "done". Use when starting any work with 2 or more things to deliver, to decide whether it needs a file (more than 5 rows, or 2 or more with any still open at the end of the day or done while the owner is away); when work that started small grows past that; when the owner asks "where are we", "what's the status", "what's left", "is there anything else to do", "is it really all finished", "did you do everything we decided"; before writing "finished", "all done" or "nothing left half-done" about such work; when resuming work after a compaction or in a new session; when closing or archiving a work file; and when the daily check reports a work file as stale, past due, closed without a report or unreadable.
type: skill
title: Work Tracking — plan, state and a separate verifier
tags:
- skill
- work
- verification
- fleet
status: active
timestamp: 2026-12-22T00:00:00Z
---
# Work Tracking

A piece of work is not finished because the agent who did it says so. Measured in
the reference deployment on seven long sessions (2026-12-21): 81 decided things were missing after "all
done", and the agent asked "what remains?" answered from its own picture and found none of them, while a
check against the written decisions found them in nine minutes. So the plan lives in a file, and someone
who did not do the work checks it — once before the owner approves the plan, once before closure.

> The trigger phrases in the description are English equivalents. The reference deployment lists the
> owner's own phrases in his language; localise them to how your owner actually asks.

## When a work file is required

**First, the list.** Before starting, write in chat the numbered list of what was decided, with rows as "The file" below
says: one per thing and per place (repo, document, system, client).

Open a work file when any of these holds:

- the list has **more than 5 rows**;
- it has **2 or more rows and any will still be open at the end of the day**, or will be done while the owner is away;
- the owner asks for one, or you are in doubt.

No work file for:

- **5 rows or fewer, all finished at once.** Close by answering the list row by row. A single row that lasts days is a memory
  that states what retires it (memory policy).
- **Questions and analyses.** What the owner approves after one is a new list, and is counted as one job, never split.
- **What already has a home:** a product requirement with its own coverage row, and a request to the other agent,
  which is a handoff file. Those rows do not count; what they leave out does (a PRD still to write,
  a trial, the open points of a receipt). A work file about product work cites requirement ids and never copies their status.

**When a small job grows:** rows already done and rows added later count. Open the file as soon as the list passes 5, or when
you must stop with 2 or more rows open.

**Known limit, accepted by the owner:** below the threshold no second agent checks the work. The number 5 is a convention, not a
measurement. It is too high if the owner finds a decided thing missing after "done" on a small job; too low if closure checks on
files of 6 to 10 rows keep finding nothing.

Work involving both agents has its file with the agent who leads; the other agent's part is a handoff named in the row.

## Where things live

In your own brain repo, committed in place and pushed:

- `work/<YYYY-MM-DD>-<slug>.md` — an open work file. The date is the day it was opened.
- `work/archive/` — closed work files, same name.
- `work/reports/` — the verifiers' reports, `<work file name>-plan.md` and `<work file name>-closure.md`.

File names use only letters, digits, dot, dash and underscore. Write work files in the language the
owner reads: the owner approves the rows, and the reference deployment writes them in the owner's
language, not in English.

## The file

```yaml
---
type: work
title: "<what the work is>"
description: "<one line>"
tags:
- work
state: open            # open | closed — the only state field; no `status`
owner: <agent>
decided_in: "<where the decisions are recorded>"
approved: ""           # the date and "<OWNER>", once the owner approved the plan
closes_when: "every row is done in the closing verifier's report, or was dropped or narrowed by the owner, with the date"
due: <YYYY-MM-DD>
audit: ""              # repo-relative path of the closure report, set at closure
timestamp: <ISO-8601>
---
```

Body, in this order: **Goal** (two or three lines); **Out of scope** (what was discussed and excluded,
so it is not rediscovered as a gap); **Deliverables** (numbered rows); **Decided by <OWNER>** (answers,
each dated); **Open questions for <OWNER>**; **Log** (append-only, one dated line per event: what was
done, each verifier run with its tokens and seconds, each answer of the owner's).

A row is one deliverable in one place, with what makes it finished:

```
7. Rule X in the instruction file of <repo> — done when: the text is on main.
```

- **One row per thing and per place.** "In every product" is four rows with four names. "All",
  "the others", "where applicable" hide exactly the rows that get dropped.
- **"Done when" is observable by someone else**: a file on main, a test that fires on a broken
  fixture, a line in a report, a date in a field. Not "implemented", not "works".
- **Where a decision cannot become an observable criterion** (a rule of judgement, a behaviour), the
  row says so: "can only be checked that the rule is written in <file>".
- **Write rows from the decisions, not from memory of them.** Open the record, the owner's messages
  and any brief, and go sentence by sentence. A criterion you add that the decision does not ask for
  is marked "(added by me)": otherwise the closure check reports it as a gap.

## Procedure

1. **Write the plan** from the recorded decisions and the owner's own messages.
2. **Plan check.** Launch a fresh agent with the plan-check prompt: read
   `references/verifier-prompts.md` and use it as written. Save its report in `work/reports/`. Correct
   the file; log what changed.
3. **The owner approves the plan**, with the rows shown to them. Set `approved`. Commit and push.
4. **Work.** After each stretch append to the Log. When the owner asks for the state, read the file and
   answer with its rows, saying for each whether it is *claimed* (you say it is done) or *verified*
   (a verifier saw it). After a compaction or in a new session, read the file before anything else: it
   is the plan, your summary is not.
5. **Closure check**, before telling the owner the work is finished. Launch a fresh agent with the
   closure prompt from `references/verifier-prompts.md`, against the pushed state. Save its report.
6. **Report to the owner** the report's counts, then the rows not done, separating *a decided thing is
   missing* from *the criterion was stricter than the decision*. Fix what is missing; a fresh verifier
   re-checks those rows and its verdicts are appended to the report.
7. **Close** when every row is done, dropped by the owner, or accepted by them as it is (logged with
   the date): set `state: closed` and `audit`, `git mv` the file to `work/archive/`, commit, push.

## Never

- **Never mark a row verified yourself.** You did the work; you may say *claimed*.
- **Never remove, merge or narrow a row on your own.** Only the owner does. If a row turns out wrong or
  impossible, it stays, with a log line, and goes to the owner as a question.
- **Never answer "what remains?" from memory.** Read the file; if the work has no file, check against
  the decision records, and say that you did.
- **Never give the verifier your summary, your conclusion, or the conversation.** It gets the
  decisions, the owner's messages, the work file and the state.
- **Never put a secret or raw client data in a work file.** It is a git file and the daily report
  quotes its name.

## Gotchas

- **The closure check runs on what is pushed, not on your checkout.** For repos, give the verifier a
  snapshot of `origin/main` (`git archive origin/main | tar -x -C <dir>`), with the commit of each.
- **A "partial" is read, not counted.** In the reference deployment's first real run six of eighteen
  partials came from criteria the plan had added on its own; that plan had skipped the plan check.
- **Host state is invisible to a file-reading verifier.** A row about something installed on the
  server needs the command's output saved where the verifier can read it, or it is "not checkable".
- **Cost, measured in the reference deployment on 2026-12-22, on Opus:** a plan check about 100k
  tokens and two minutes; a closure check over four repos about 200k tokens and seven minutes.
- **The daily check reads `work/`** as you (`agentic-divergence-check`, in `templates/infra`): it lists
  open files with their age, and reports a file open past `due`, open with no commit for 7 days,
  closed or archived without an existing `audit` report, with `state` disagreeing with its folder, or
  unreadable. A stale file is updated or closed, never touched to reset the clock.
- **Adopting this with WIP memories already open:** leave them as they are until their work ends; new
  multi-session work gets a work file, not a WIP memory. The reference deployment chose not to convert
  them.

## Related

- Read `references/verifier-prompts.md` at steps 2 and 5: the two prompts and what each verifier is given.
- `policies/memory-policy.md`, "Episodic memories close themselves" — what still belongs in a memory.
- `advisor-review` — a second opinion on a judgement; this skill checks a plan and a result against
  decisions. Different jobs: do not replace one with the other.
