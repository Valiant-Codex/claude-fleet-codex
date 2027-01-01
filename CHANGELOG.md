# Changelog

All notable changes to **claude-fleet-codex** are documented here. The format is based on
[Keep a Changelog](https://keepachangelog.com/), and the project follows
[Semantic Versioning](https://semver.org/). Pre-1.0: the framework is still evolving, so minor
versions may include structural changes. `1.0.0` is reserved for a deliberate "stable and proven"
milestone.

## [Unreleased]

### Added

- `codex-review close`, `archive`, `unarchive`: a chat whose work is done gets a ✓ and is archived after 7 days with no message; writing to it brings it back. Only
  chats an agent opened. The rule is in the `codex-review` skill; an agent named in `scripts/codex/sudoers` needs the new line there.

### Changed

- `docs/second-model-review.md`, `codex-remote.service` (comment): a computer pairs with the Codex server like a phone; SSH is the fallback, with its trap described.
- `codex-review` skill: each round's answers end with the count of serious findings accepted, accepted in part and rejected.

## [0.18.2] — 2026-12-31 — provision-agent: root stays out of the agent's home

### Security

- `provision-agent`: the systemd unit is written, and the retired one removed, as the agent. Root could follow a symlink there and leave in a system
  folder a file the agent owns. New test: `provision-agent.test.sh`.

## [0.18.1] — 2026-12-31 — Codex: root stays out of its home

### Security

- `install-host-services`: Codex's home is written as the user `codex`. Root could follow a symlink there and hand that user a system folder.

### Fixed

- `codex-update`: if the server is on and does not answer on a new version, it goes back to the previous one and fails.
- `install-host-services`: says when Codex was installed only in part.
- `docs/second-model-review.md`: says that the public version of the Codex pieces was tested but never installed from zero.

## [0.18.0] — 2026-12-30 — A second reviewer from another model

### Added

- `docs/second-model-review.md`: OpenAI's Codex as an optional second reviewer of Claude's plans. Why, the evidence and its limits, what you accept, set-up, removal.
- `codex-review` skill: the rounds, the file names, when to stop.
- `templates/infra`: `codex-review` (the command), `codex-update` (daily update after checksum and a test start), `codex-remote.service`, Codex's instructions,
  configuration and sudo rule, with tests. Installed only where a Unix user `codex` exists; the owner turns them on.

### Fixed

- `advisor-review`: the command for an advisor on an exact model did not start, because the prompt came after `--allowedTools`.
- `agentic-divergence-check`: when the live settings differ from git, the message says to compare first; re-running `provision-agent` overwrites the live file.

### Changed

- `knowledge-governance-workflow`: `working-doc` covers the files of a review round; a decision amended more than once says at its top what holds today.
- `agent-audit`: approvals are one question per change, never one yes for a whole block.
- `advisor-review`: a second round goes to a model no weaker than the author's.
- `docs/memory.md` and `memory-review.md` still filed rules in the index; a rule that must hold goes in `CLAUDE.md`.

## [0.17.1] — 2026-12-25 — Findings of the first prompt audit

### Fixed

- `decision-loop`: content to approve goes in the question itself, not only in `preview`, which some clients do not show.
- `agent-audit` still called the index limit silent; builds from 2.1.354 warn at start-up.

## [0.17.0] — 2026-12-25 — Opus 5.6: builds, models and the memory index

### Added

- `docs/runtime.md`: which build, model and effort a resumed topic runs on, and how to move it.
- `docs/context-budget.md`: when a long session compacts.
- `agent-audit`: the vendor's prompt audit at every audit and after a change of main model.

### Changed

- **The memory index is recall, not a rule** (`memory-policy.md`, `docs/memory.md`, `agent-audit`): since Claude Code
  2.1.348 it is no longer presented as instructions to follow exactly. A rule that must hold goes in `CLAUDE.md`.
- `templates/infra/bin/claude-routine`: a new routine starts from `claude-sonnet-5-6`.
- `patch-management`: a Claude Code update is done only when the topics run it.

### Fixed

- `advisor-review` said a sub-agent alias always gives the current model; your own family's alias gives your session's version.
- `decision-loop` quoted a vendor sentence no longer on the page.
- `docs/context-budget.md` said any model measures the same context; it holds only within a model generation.
- `docs/memory.md`, `docs/context-budget.md` and `docs/divergence-check.md` called the index limit silent; current builds warn.
- `docs/runtime.md`: `SessionStart` also fires for `fork`.
- The brain template's `deploy/README.md` says `keep-coding-instructions` has no effect on newer models.

## [0.16.3] — 2026-12-24 — Two wrong instructions in `manage-agents`

### Fixed

- Sleep and waking said to re-run `install-host-services` by name; the installed copy refuses, so they now say
  to run it from the infra clone.
- `agent-ops-and-portability.md` still said a mistyped topic stops at `StartLimitBurst`; the unit has no limit.
- `claude-topic rename` says so when the topic does not start again after an unwritable registry.

## [0.16.2] — 2026-12-24 — The last leftovers of the review

### Fixed

- `claude-topic list` keeps warning about a registry change whose commit failed; `new` leaves no temporary file
  behind a failed write.
- `docs/config-model.md` and the `kb-sync` header said any uncommitted edit makes the sync skip a repo.
- `agent-ops-and-portability.md` still gave `rotate` as the fix for a dead bridge; `fork` comes first.
- `<ORG>/kb-agent-template` is marked optional in the access matrix and in `github-access.md`.

## [0.16.1] — 2026-12-24 — Leftovers of 0.16.0 found by the closing check

### Fixed

- `README.md` and `docs/config-model.md` still left `install-host-services` out of the move to a new VPS.
- `fleet-brain-change` still said in three places that any uncommitted edit stops the sync; it stops once origin
  changes the same file.
- `fleet-monitoring` names `ROSTER_FILE`, the one override the monitor reads besides its seven settings.

## [0.16.0] — 2026-12-24 — A rename in the app reaches the registry; an accuracy pass over the docs

### Added

- `templates/infra/bin/claude-topic`: a topic renamed in the Claude app keeps its link, and the next `list`,
  `restart`, `stop`, `rotate` or `fork` copies the name into `deploy/topics.tsv` and commits it. `list --json`
  only reads. New cases in `tests/claude-topic-rename.test.sh`, which fail on the 0.15.3 script.
- `manage-agents`: how to put an agent to sleep and wake it. The docs and the scripts already assumed dormancy;
  no procedure shipped.
- `knowledge-governance-workflow`: how to read a decision record and tell whether it has been superseded.
- `fleet-monitoring`: two known causes of a false "behind origin" line.
- `templates/infra` and `templates/kb-agent-shared` ship a `.gitignore`, as `docs/secrets.md` already said.

### Changed

- **`claude-topic list` prints the name first and the key last.** A script that reads its columns must change;
  `list --json` is unchanged.
- **`agentic-monitor.env.example` ships `MONITOR_EXPECT_CONTAINERS` and `MONITOR_HTTP_CHECKS` empty**, with the
  Dokploy values in a comment: a box without Dokploy alarmed forever. A box with it must fill them in.
- The brain template's `CLAUDE.md` imports `memory/distilled-memory.md`, as `agent-template.md` and `agent-audit`
  already said.
- A dead bridge is repaired with `fork` first in every message and comment; some still said `rotate`.
- `README_AGENT.md` copies the root-agent skills into its brain and commits what `provision-agent` leaves behind.
- `work-tracking`, the memory policy, the brain template, `docs/` and the READMEs say when work gets a file: more
  than 5 things to deliver, or 2 or more with any still open at the end of the day or done while the owner is
  away. Below that, a numbered list in chat answered row by row. Reason: "more than one session" separated
  nothing, since a session can last days.
- The root-agent is the sole writer of `kb-agent-shared` everywhere: `fleet-brain-change`, `approval-policy.md`,
  `github-access-policy.md` and `references/github-access.md` each allowed another writer, against `skillify`.
- The four root-agent skills say in their description when to use them.
- `README.md`: the OpenClaw and Hermes Agent comparison checked again in December 2026; both keep Markdown memory,
  have their own apps and can run several agents.
- `docs/context-budget.md`: a second measurement (2.1.358): own content now weighs as much as the MCP listings.
- `docs/getting-started.md`: Hetzner plans and prices of December 2026 (CX22 and CX32 are withdrawn), the console's
  root password, the Tailscale re-check.
- `docs/console.md`: the Work, Routines and Backups pages of the reference console.

### Fixed

A whole-repo review and a simulated first install found these. **Bring-up, where a newcomer got stuck:**

- `docs/getting-started.md` never made `sudo` passwordless, which `README_AGENT.md` checks for.
- `github-access.md` never ran `gh auth setup-git`, so `gh` worked and `git` on a private repo did not.
- `README_AGENT.md` never marked the home folder as trusted; it ran the monitor's dry run before `HC_URL` was
  set; `UPDATE_HC_URL` was called optional and is not.
- `docs/portability.md`, `docs/secrets.md` and `agent-ops-and-portability.md` left `install-host-services` out of
  the recovery steps. `manage-agents` copied files into folders that did not exist yet.
- The brain template named files it does not ship, which the daily check reports as drift.

**Scripts:**

- `agentic-divergence-check`: a host without Dokploy was drift every day; a new frontmatter finding on a red check
  was never told.
- `memory-mirror`: one deleted memory failed the unit again on every quiet night after it.
- `provision-agent`: a failed clone did not stop it; a topic that died at once was reported as up.
- `install-host-services`: run from its installed copy it died without a word.
- `claude-topic`: a failed registry write during `rename` left the topic stopped; `new` advised editing the registry
  by hand; `archive` recorded the old name.
- `claude-routine approve` refuses a definition that `enable` and `exec` would refuse.

**Docs and skills:**

- `docs/monitoring.md` still said topics are rotated at every boot (retired in 0.10.0).
- `docs/memory.md` said Git wins over the runtime memory; the policy says the live system decides.
- `docs/getting-started.md` did not install `python3-yaml`, which the daily divergence check needs.
- `manage-agents`, removal: a stopped topic kept its enablement link, and routines were not mentioned.
- `fleet-monitoring` listed four of the seven settings `agentic-monitor` reads.
- `docs/divergence-check.md` named a test file that does not exist; `docs/app-layer.md` named a console removed in
  November; the 0.15.3 entry below had no link.

## [0.15.3] — 2026-12-23 — The secret manager does not live on the box

### Changed

- `docs/secrets.md` no longer recommends Vaultwarden on the VPS. It recommends an encrypted offsite backup of the
  files that hold secrets, with its password in the owner's own password manager. Reason: a vault on the box is
  lost with the box and is inside root's reach. The reference deployment removed its own on this date.
- `README_AGENT.md`, `docs/app-layer.md`, `docs/getting-started.md`, `docs/reference-architecture.md`,
  `docs/README.md` and the `manage-agents` operations reference follow.

## [0.15.2] — 2026-12-22 — The brain template tells the agent to invoke work-tracking

### Changed

- `templates/kb-agent-template/CLAUDE.md`: the paragraph on multi-session work now says to invoke the
  skill `work-tracking` before opening, updating, closing or reporting on a work. Reason: in a trigger
  test a fresh agent read the work file directly and answered correctly, but skipped the skill, where
  the plan check and the closure check live. With the new line two fresh agents out of two invoked it.

## [0.15.1] — 2026-12-22 — The work-files skill is renamed work-tracking

### Changed

- `templates/kb-agent-shared/skills/work-files/` is now `skills/work-tracking/`; its `name:`, the brain
  template's `CLAUDE.md` paragraph, the `work/` READMEs, the policies and the docs follow. The first
  name described the file, not the job. The folder `work/` and the frontmatter type `work` are
  unchanged. A deployment that installed 0.15.0 the same day renames the folder and its symlinks.

## [0.15.0] — 2026-12-22 — Work files with a separate verifier; a new alarm is told even while red

### Added

- `templates/kb-agent-shared/skills/work-files/` (+ `references/verifier-prompts.md`): multi-session
  work keeps its plan and state in one work file in the agent's brain (`work/<date>-<slug>.md`, then
  `work/archive/`; verifier reports in `work/reports/`). One row per deliverable per place, each with an
  observable "done when"; a fresh agent checks the plan before the owner approves it and every row
  against the pushed state before closure; the worker never marks a row verified; only the owner drops
  or narrows a row. Reason: agents declared long work done from their own picture and missed decided
  items (measured in the reference deployment, 2026-12-21).
- `templates/infra/scripts/agentic-divergence-check`: `check_work`, run as the agent (`python3 -I`,
  empty environment, no symlink followed, file names and fixed words only): `[info]` per open work file
  and its age; drift for open past `due`, open with no commit for 7 days, closed or archived without an
  existing `audit` report, `state` disagreeing with its folder, or unreadable. The reference and
  dormant-actor passes skip `work/`. `tests/divergence-work-files.test.sh` (26 failures on the 0.14.0
  script).
- `templates/kb-agent-template/work/` (three READMEs) and the work-file paragraph in its `CLAUDE.md`.
- `docs/multi-agent-governance.md`: the handoff ledger as a second shape beside chat relay — one file per
  request in a repo no agent auto-loads, triggered by the owner's typed line, receipts in the file — with
  the reference deployment's before/after counts and its rules.
- `fleet-conduct.md`: commit only in your own linked worktree in a clone other sessions share, land with
  `git push origin HEAD:main`; sub-agents use a cheap model for mechanical work and the strongest model
  for anything that needs reasoning.
- Fixture suites: `agentic-monitor`, `divergence-report`, `memory-mirror-secrets`, `kb-sync`,
  `install-host-services`, `claude-topic-netwait`, `claude-topic-list-cost`; each fails on the 0.14.0
  scripts.

### Changed

- `knowledge-governance-workflow`: `work` joins the closed type vocabulary (eleven values); the
  divergence check accepts it.
- `policies/memory-policy.md`, "Episodic memories close themselves": work that spans sessions is a work
  file, not a memory; an episodic memory is a short-lived fact that states what retires it; WIP
  memories already open stay until their work ends. A handoff is never a memory.
  `agent-audit/references/memory-review.md` §6 follows.
- `templates/kb-agent-template/CLAUDE.md`: the retirement paragraph speaks of facts, not handoffs;
  the handoff placeholder names both shapes.
- `policies/approval-policy.md`, `knowledge-governance-workflow`, `skillify`, `fleet-brain-change`:
  "pushed" is verified with `git rev-list origin/main..HEAD`, not `git status -sb`; a shared skill is
  written in a `kb-agent-shared` worktree, never through `shared/`.
- `agent-template.md` "What loads at launch" and the `CLAUDE.md` preamble: MCP tool names and
  instructions load too; `/context` is the authoritative list.
- `agent-template.md`, `index.md`, `fleet-brain-change`: handoffs are relayed in chat or kept in a
  ledger, never in `kb-agent-shared`.
- `patch-management`: a version pinned in the PaaS env beats the compose default; pin in
  `compose.yaml`, verify the running image.
- Skill counts (eight), the brain shape (`work/`) and the test list updated across `README.md`,
  `docs/`, `templates/kb-agent-shared/` and `templates/infra/README.md`.

### Fixed

- `templates/infra/scripts/agentic-monitor`: a new problem on a check already red reached nobody
  (healthchecks notifies only on a change of state); it now sends a success then the `/fail`, once per
  new problem, names compared without moving figures, a crash loop alarmed at its third cycle. A check
  run as an agent that did not reach its end read as "all topics active"; it is
  `agent-check-failed[<agent>]`. `MONITOR_HTTP_CHECKS` never fired (`000` became `000000`).
  `--dry-run` leaves the alarm state alone.
- `templates/infra/scripts/agentic-divergence-check`: the same one-message-per-new-finding rule, with
  what was told kept in `DIVERGENCE_TOLD_FILE` (set by the unit; a run by hand neither compares nor
  remembers); a failed `apt-get update` is drift (`Error-Mode=any`, one retry); a bootstrap path with a
  `<placeholder>` is a pattern, not a missing file; a duplicated block at the top removed.
- `templates/infra/scripts/memory-mirror`: Anthropic, OpenAI and Google key shapes, and secrets as they
  stand in Markdown, JSON and YAML; a scan that could not run is a failure, not clean; what is pushed is
  the private copy that was scanned; one run at a time per agent, the lock not passed to the agent's
  commands.
- `templates/infra/scripts/kb-sync` + `kb-sync.service`: one hung pull stopped every repo after it; each
  pull now has a time limit (`KB_SYNC_PULL_TIMEOUT`, 120 s). `kb-sync.service` and
  `agentic-divergence-check.service` get `TimeoutStartSec`, so a hung run becomes a failed unit.
- `templates/infra/bin/claude-topic`: `list --json` read every transcript once per topic (8 s for four
  topics in the reference deployment); now once. The network wait accepted curl's `000` (nobody
  answered) as an answer, and did not count a hung probe.
- `templates/infra/bin/claude-routine`: `disable` and `delete` clear a failed run, which the monitor
  otherwise reported every 5 minutes.
- `templates/infra/scripts/install-host-services`: step 0 did not stop on an uncommitted `fleet-dormant`.

### Reference deployment, not ported

- `git-guard` (pre-commit and pre-merge-commit hooks refusing commits in a shared main checkout and
  env-named files, its installer, its repo list, the daily-check section): a new mechanism of its own,
  about 150 lines of hooks plus a check section of about 115 lines interleaved with the landing audit
  below. The convention it enforces is in `fleet-conduct.md`; the hook is a candidate for its own
  release.
  `codex-propagation-check` reports its guards as gaps.
- `land`, `gate-guard` and the pre-push landing hook: the reference deployment's product-repo landing
  step (gate, review, push), tied to its product repos and its review command.
- `youtube-transcript`: a shared skill built on one paid third-party transcript API.
- A firewall guard for one agent's local MCP port, its monitor and check lines: deployment-specific.
- The backup installer fixes, the usage-limit resume hook guards, app-stack version bumps and
  runbooks, as in earlier releases.

## [0.14.0] — 2026-12-07 — Routines approved by hash; topics gain rename and archive; a stop says what it could not end

### Added

- `templates/infra/bin/claude-routine` (+ four fixture suites): local scheduled routines. A definition
  lives in the agent's brain repo (`routines/`); only bytes matching a root-owned approved copy run;
  `approve`, `enable`, `run-now`, `disable`, `delete` are root-only; units are written to
  `/etc/systemd/system`. Installed by `install-host-services` (no timer enabled).
- `templates/kb-agent-shared/skills/agent-routine/`: the agent's side of a routine (create, change,
  remove, read a run). States that a non-empty `permissions.allow` or `additionalDirectories` in the
  agent's settings makes every run refuse.
- `templates/infra/bin/claude-topic`: `new "<Name>"` derives the key; `key-for`; `rename` (registry row,
  commit, then fork: new session id and link); `archive` (copy the conversation out of reach of
  `cleanupPeriodDays`, then remove); `list --json` publishes `app_name`. Fixture suites for name,
  rename and archive.
- `templates/kb-agent-template/deploy/claude-settings.json`: registers `claude-topic-session-hook` as a
  SessionStart hook, which the docs and the divergence check already assumed.
- `templates/kb-agent-template/CLAUDE.md`: a permission rule is not a place for a secret; the wider
  definition of credential exposure; the destructive gate is about recoverability, with discovery
  output shown first; a green check is not a verified change, and a gate is never disabled to land work.
- `docs/runtime.md`: the topic verbs and their costs; long-running processes under another uid; a
  Routines section. `docs/console.md`: rename, archive, routines as a second CLI to wrap.

### Changed

- `knowledge-governance-workflow`: `routine` joins the closed type vocabulary (ten values);
  `agentic-divergence-check` accepts it.
- `topic-management`, `manage-agents`: create by name, rename, archive vs remove, manual restore of an
  archive. `fleet-monitoring`: no web console assumed for host access.
- `docs/config-model.md`: Tier 3 is no longer "the only step" that installs executables
  (`install-host-services` does) or writes units (routine `enable`/`run-now`); Tier 2 stays inert.
  Skill counts (seven), the brain shape (optional `routines/`), prerequisites (`python3-yaml`, `jq` for
  tests) updated across `README.md`, `README_AGENT.md` and `docs/`.

### Fixed

- `templates/infra/bin/claude-topic`: `stop` and `remove` read the unit's cgroup before stopping and
  report processes the stop could not end (another user's, e.g. a build user's dev server started from
  the topic), which keep the unit loaded as a ghost; `remove` says "Gone for good" only when clean.
  Detection only: exit codes unchanged. Fixture suite fails 13 times on the 0.13.0 script.
- `templates/infra/scripts/kb-sync`: skips linked worktrees, which are a session's working copy.
- `README_AGENT.md`: a misnamed brain is reported by every host script, not missed silently.
- `templates/kb-agent-shared/policies/github-access-policy.md`,
  `templates/root-agent-skills/manage-agents/references/github-access.md`: a reference-deployment repo
  name replaced by a placeholder.

## [0.13.0] — 2026-11-10 — Memory topic folders and retirement at close; skills carry their traps

### Added

- `templates/kb-agent-shared/policies/memory-policy.md`: two rules. Episodic memories close themselves
  (written with their closing condition; the closing session moves the file to the store's `archive/`
  and drops its index line). The index lists topics, not memories (cross-context rules, closed questions
  and action-triggered traps keep a line; the rest sits in one-level topic folders with an `index.md`).
  Also: a runtime/canonical disagreement is settled by the live system, not by a tier.
- `templates/kb-agent-shared/skills/agent-audit/references/memory-review.md`: the whole-store review
  procedure behind pass 4. `agent-audit/SKILL.md` points to it and gains the topic-folder sort.
- `templates/infra/tests/`: fixture tests for `memory-mirror` and `claude-topic-session-hook`; each
  failing case is shown to fail on the 0.12.0 scripts.
- `templates/kb-agent-template/CLAUDE.md`: the retirement rule, under "Your durable memory".
- `templates/kb-agent-shared/skills/skillify/SKILL.md`: descriptions lean slightly pushy (models
  under-trigger); every file a skill points to is labelled "run" or "read".
- Traps moved from memory into the skills that load when the work happens: `topic-management` (fork
  first for a dead bridge, the HTTP 403 class, drift after `/clear` is repaired with `remember`, a
  restart drops a pending question, what loads only at start, `mcp-park` by full path and user scope
  only); `advisor-review` (the 5-hour limit, a dead sub-agent returns nothing); `decision-loop` (grep the
  doctrine by quoted phrase, the four supersession fields, content inside the question, options inherit
  the framing); its research brief (vendor docs last, WebFetch truncation, fabrication fills the gap);
  `knowledge-governance-workflow` (sweep after a fact changes, no deleted path in backticks, stage by
  path, shared checkouts); `agent-audit` (extraction debt, correcting a stale fact, unpushed commits,
  liveness from transcript timestamps); `fleet-brain-change`, `fleet-monitoring`, `patch-management` in
  `root-agent-skills/`. Descriptions name the situations that should fire each skill.
- `docs/skills.md`: the three authoring rules.

### Fixed

- `templates/infra/scripts/memory-mirror`: the count guard counted top-level memories only, so every
  retirement to `archive/` read as a deletion and failed the unit; reachability now follows topic
  folders (`MEMORY.md` → `<folder>/index.md` → memory), `archive/` exempt, nested folders refused.
- `templates/infra/bin/claude-topic-session-hook`, `templates/infra/bin/claude-topic`: after a `/clear`
  the hook waited for a bridge line that is written only at the first message, gave up, and left the
  topic showing drift; it now reads the process's own session file. `status` no longer reports ALREADY
  SPLIT for a fresh clear, whose suggested restart would have undone it.
- `templates/infra/scripts/agentic-divergence-check`: bootstrap paths resolve against sibling repos
  too, not only the brain.
- `templates/infra/scripts/agentic-monitor`: `--dry-run` printed `HC_URL`, a capability URL, in full.
- `docs/monitoring.md`, `README_AGENT.md`, `root-agent-skills/fleet-monitoring`: the alert-chain test
  put `HC_URL` on the command line; it now reads the URL inside a root shell.
- `topic-management` and `mcp-park`'s warning sent a dead bridge to `rotate`, which discards the
  history; `docs/runtime.md` said only `rotate` mints a new bridge id. `fork` is the first fix.
- `docs/memory.md`: retiring an episodic memory said "delete the index line, the file stays", which now
  fails the mirror; it moves to `archive/`.

### Reference deployment, not ported

- The nightly offsite backup (Backrest + restic to one storage provider), its success marker, the
  monitor's freshness check and its installer: provider-specific. `codex-propagation-check` reports
  `install-backup` as a gap on purpose.
- The divergence check leaving its report for a dashboard this template does not ship.
- The usage-limit resume hook guards, as in 0.12.0.
- Traps specific to the reference deployment's own stack (its PaaS, DNS provider, workflow engine,
  website build), moved into its private skills.

## [0.12.0] — 2026-10-01 — skillify interviews the owner; agent-audit reads a transcript

### Added

- `templates/kb-agent-shared/skills/skillify/SKILL.md`: a mode check first (an existing skill under
  any name that covers the job means update, not create), and an interview before writing a skill
  that serves the owner's workflow — seven topics in blocks of 2–4 questions, then a plain-language
  summary the owner approves before any file is written. Owner's workflow with the owner absent: do
  not write it. An internal skill written alone answers the seven topics in its commit body. The
  owner's example phrases become the eval prompts verbatim.
- `templates/kb-agent-shared/skills/agent-audit/SKILL.md`: pass 5, measure one run from its session
  transcript (tool counts, timestamps, order, breached bounds) rather than asking the agent. The only
  pass that sees what the agent did instead of what the brain says.

### Fixed

- `templates/kb-agent-shared/skills/decision-loop/SKILL.md`: the premortem citation. The "+30%
  reasons generated" figure was attributed to Veinott, Klein & Wiggins 2010, which measured plan
  confidence; it is Mitchell 1989 alone, never independently replicated. The step is now justified by
  the overconfidence effect only.
- `templates/infra/scripts/agentic-divergence-check`: skip `skills/synced/`, where Claude Code writes
  the account's claude.ai skills and overwrites them on every sync. The check reported vendor files
  without an OKF `type`, and the bucket itself as a skill with no `SKILL.md`. Pruned by exact path.
- `templates/kb-agent-template/.gitignore`: ignore `skills/synced/`, so the nightly commit does not
  carry vendor skill bundles into the brain repo.
- `docs/divergence-check.md`: the exemption list named two of the four exemptions.

### Reference deployment, not ported

- A PostToolUse hook that tells a session to arm its own resume before the account's 5-hour usage
  limit, with two divergence-check guards for it. It reads usage from statusline snapshots written by
  a dashboard this template does not ship, so here it would be installed and do nothing. Its main
  case, a resume after a real block, is not yet proven. `codex-propagation-check` reports those two
  guards as gaps on purpose.

## [0.11.2] — 2026-09-14 — advisor-review: choosing the model, and briefing a second round

### Added

- `templates/kb-agent-shared/skills/advisor-review/SKILL.md`, two sections. "Choosing the model": the
  sub-agent tool names model families only; an exact version runs as a read-only CLI session
  (`claude -p --model <id> --allowedTools …`), and the advisor states its model id in its first line.
  "The second round, when a plan will be executed": briefed with the revised plan and the history on
  purpose, for residue and regression rather than diagnosis. The 2026-09-13 numbers (three rounds,
  three models, returns falling from the second) are recorded as one observation; the standing
  one-pass rule is unchanged.

## [0.11.1] — 2026-09-13 — What loads at launch is stated once; the other copies become pointers

### Fixed

- `templates/kb-agent-shared/templates/agent-template.md`: rewritten. New section "What loads at
  launch" is the single statement of the always-on set (five inputs, four-hop imports, no byte budget,
  the index read limit). Removed: the three-input enumeration and the "voice stated verbatim in
  CLAUDE.md" sentence that contradicted the next paragraph, both introduced in 0.11.0; dated
  measurements in the body.
- Stale copies of the launch-loading fact, replaced by a pointer to that section:
  `docs/architecture.md`, `README_AGENT.md`, `docs/portability.md`, `templates/kb-agent-template/README.md`
  (two places), `templates/kb-agent-shared/bootstrap.md`. "identity and voice" removed where it
  described `CLAUDE.md`.
- `templates/kb-agent-shared/skills/agent-audit/SKILL.md`, `skills/knowledge-governance-workflow/SKILL.md`:
  "always-on budget" wording (the budget was retired in 0.8.10).
- `templates/infra/scripts/__pycache__/failopen-lintcpython-312.pyc` untracked (committed by 0.11.0's
  `git add -A`); `.gitignore` gains `__pycache__/` and `*.pyc`.

### Changed

- `CONTRIBUTING.md`: step 1 names `diff -rq` and says which files the diff cannot see; step 2 says
  CHANGELOG entries record and do not explain; the pre-tag list adds `py_compile` for Python tools,
  a staged-artefact check, a whole-repo search for every fact a release retires (synonyms, not one
  phrasing), and one read of the release's own diff for self-contradiction — the last two marked as
  judgement, not mechanism.

Not built, on three independent advisor passes: a release-delta script (paths already mirror; a log
cannot see a hunk missed earlier) and a template smoke test (duplicates `agentic-divergence-check`,
needs a placeholder vocabulary, would not have caught prose).

## [0.11.0] — 2026-09-13 — Fleet-common conduct stated once, imported by every CLAUDE.md

The Opus 5 system card (24 July 2026, §2 and §6.5) measures a model that states answers it is unsure
of with confidence, hallucinates facts more than its predecessor, and agrees more readily when pushed
on something it knows is wrong. The vendor's first named mitigation is explicit permission to admit
uncertainty. No always-on surface in this framework carried it, and until now the only way to add an
every-session rule was to paste it verbatim into each agent's `CLAUDE.md`, where N copies drift. The
reference deployment tested the alternative: an `@shared/<file>` import in `CLAUDE.md`, resolved
through the committed `shared` symlink to the sibling clone, expands at launch, shows under the symlink
path in `/context`, and raises no approval dialog. So a fleet-common rule can now be stated once.

### Added

- **`templates/kb-agent-shared/fleet-conduct.md`** — three model-independent rules: distinguish what you
  verified from what you recall, and say which ("I don't know" is a complete answer); a fact that will
  change a decision carries its check in the same breath or is labelled *unverified*; when the owner
  disputes a fact you verified, show the source again and move only on new evidence. The template
  `CLAUDE.md` imports it with `@shared/fleet-conduct.md`. **Only conduct that holds for any model
  belongs there.** Tuning for one model — verbosity, self-verification, correction narration, subagent
  caps — goes in the agent's output style or the harness: on another model it can do harm (the Opus 5
  prompting guide says to remove self-recheck instructions; the Fable 5 guide wants them on long runs).
  The cost is named and accepted: the file widens the always-on surface that reaches every agent
  through the unreviewed sync timer, the same exposure class as `shared/skills/`, now at every launch.
  No new writer, no new channel.
- **`decision-loop` step 4 carries a note** distinguishing its advisor pass from the self-verification
  the Opus 5 guide says to remove: a fresh agent that never saw the reasoning it attacks is the
  writer/verifier split the vendor's *Best practices for Claude Code* endorses, not a "double-check
  your answer" instruction. Never add generic re-check phrasing to that skill.

### Fixed

- **The template `CLAUDE.md` described a runtime that no longer exists.** It called itself "the only"
  always-on file (false since 0.8.6 moved voice to output styles, and false again with imports), still
  carried an inline **Voice** paragraph, said imports resolve "to depth 5" (the vendor's memory docs:
  four hops), and told authors to keep the file under ~20 KB with a 40k-character soft threshold — the
  budget 0.8.10 retired and a threshold not on the current docs page. It now names the five always-on
  inputs (this file, its imports, the skills' descriptions, the output style, the auto-memory index),
  points voice at the output style, imports `fleet-conduct.md`, and states the recorded position: no
  byte budget, "under 200 lines per file" as the vendor's guidance, instruction count and ambiguity as
  the levers. Emphasis was rationed from 24 bold spans in 85 lines to the rules whose breach is
  expensive — the vendor's own rule is that if many lines are emphasised, none stands out.
- **`agent-template.md`** said `CLAUDE.md` is "the only file the runtime loads" and kept the ~20 KB
  budget; both corrected, and two paragraphs added: the output style as the second always-on file, and
  fleet-common rules as the one exception to "stated verbatim".
- **`docs/divergence-check.md`** claimed the check keeps `CLAUDE.md` "inside a 20 KB working budget"
  fourteen lines above the paragraph explaining that no such budget is asserted. `README_AGENT.md` and
  `docs/portability.md` no longer call `CLAUDE.md` the only auto-loaded file.

### Reference deployment, not ported

The same pass deleted one duplicated rule from the root agent's `CLAUDE.md` (a "before any mutation,
wait" principle that contradicted "commits and PRs need no ceremony" while the gate list already stated
it correctly scoped) and declined to add the Opus 5 guide's narration-cadence line to the output
styles: the vendor says a technique measured on one model must be re-checked before applying it to
another, and names Fable 5.1 as having the opposite tendency. Deployment-specific; recorded here so
nobody ports the cadence line as an improvement.

## [0.10.1] — 2026-09-12 — Renamed to claude-fleet-codex: named for what it is, a Claude Code fleet, not a portable one

Nothing executable changes in this release; it is a patch by the owner's call because every script,
unit and template behaves exactly as in 0.10.0. What changes is what the repo says about itself.

### Changed

- **`agentic-codex` is now `claude-fleet-codex`.** Three reasons. The repo runs on Claude Code and on
  nothing else, and the old name did not say so. "Agentic" had stopped meaning anything. And a name of
  the shape `claude-…-codex` needs a real word between the two — `fleet`, which is already the repo's
  own vocabulary (`fleet-agents`, `fleet-dormant`, the roster) — because `claude` and `codex` adjacent
  read as a hybrid of two vendors' products, which this is not. GitHub redirects the old name for
  clones, fetches and links; update your remotes when convenient
  (`git remote set-url origin https://github.com/<ORG>/claude-fleet-codex.git`). Tags and release
  subjects before this version keep the old name in their text; they are history.
- **The claim that brain content ports to another harness is retired.** It was stated with an honest
  accounting since 0.7.0 and it stopped being true as the framework grew: `CLAUDE.md` and its `@`-imports,
  the auto-memory store and its index cliff that the memory model is built around, the `SKILL.md` format,
  the sub-agent-based skills (`decision-loop`, `advisor-review`, `agent-audit`), the settings schema and the
  SessionStart hook, and a topic's very identity (a Remote Control bridge) are all Claude Code's. Point
  another harness at a brain and you get Markdown it cannot act on; nothing here was ever exercised
  elsewhere. `docs/portability.md` is rewritten around the two things that are true: **the deployment
  moves between machines** (Git as source of truth plus one provisioning step — exercised), and **the
  ideas travel** — a brain as a Git repo of Markdown on GitHub, a shared governance repo every agent reads,
  one explicit provisioning boundary, persistent agents as supervised services under separate Unix users,
  a nightly memory mirror, a structural drift check, a dead-man's switch, decision records with a
  human-gated autonomy line. Rebuild those on any harness; do not copy these files to one. The README,
  `architecture.md`, `config-model.md`, `reference-architecture.md`, the brain template's README and the
  shared bootstrap no longer promise otherwise.

## [0.10.0] — 2026-09-12 — Topics resume at boot; rotation is a verb you run on purpose

Since 0.6.5 a `rotate-on-boot` unit abandoned every topic's conversation at each reboot, on the
premise that a reboot kills the server-side Remote Control bridge and a resumed session would announce
a dead id forever. On a current runtime the premise no longer holds, and the cost — every topic blank
after every kernel or glibc reboot — was being paid for nothing. The reference deployment measured it:
on Claude Code 2.1.270, fifteen plain-resumed topics reconnected to their **pre-reboot** bridge ids with
full history, once by a manual restore an hour after a reboot and once at boot itself. The vendor now
documents the mechanism (`claude --resume` reconnects to the session recorded in the conversation, and
since v2.1.232 mints a replacement itself when the server reports it gone). The boot rotation was
throwing history away to obtain a bridge the runtime keeps.

### Changed

- **The `rotate-on-boot` unit is gone.** At boot each `claude-topic@<key>` unit does what it did between
  boots: resume the stored conversation. `templates/infra/systemd/claude-topic-rotate-on-boot.service` is
  removed; `provision-agent` no longer installs or enables it and instead **removes a stale copy** (unit
  file plus `WantedBy` link) from an agent provisioned before this release — a leftover would blank every
  conversation at the next reboot. `agentic-divergence-check` stops excluding the unit from its
  "unexpected user units" assertion for the same reason: a leftover is drift now, not fleet code.
  **Runtime dependency stated in `docs/runtime.md`: ≥ 2.1.232.** The vendor's own "reconnect history"
  note shows the resume-time behaviour changed four times between 2.1.200 and 2.1.232.
- What this does **not** cover is stated in the same place: a topic that comes back announcing its old
  bridge id while the server has forgotten it — the client sees no failure, so nothing is minted. That
  shape was observed once, after a crash reboot on 2.1.224, and was the reason the boot rotation existed.
  Nothing local can detect it (the standing "active is not reachable" rule is unchanged). After a reboot,
  open the apps; a topic that answers "session can't be found" gets `fork`.

### Added

- **`claude-topic fork <key>`** (`templates/infra/bin/claude-topic`): same conversation, new sessionId,
  new bridge id, **history carried over** — `claude --resume <sid> --fork-session --remote-control`.
  The recovery verb for a bridge that is really dead, where `rotate` would cost the context. Same shape
  as `rotate`: the source sessionId is appended to `topics.rotated` before anything changes and the verb
  refuses if it cannot; the new sessionId is captured after start. The fork happens inside `run` at exec
  time through a one-shot marker (`~/.config/agent/fork-next/<key>`) that `run` consumes **before** exec,
  so a fail-loop can never fork twice. The history upload is observed behaviour, not documented by the
  vendor — which is exactly why it is a verb you run on purpose and not the boot path.
- **`claude-topic run` waits for the network before exec** — bounded (120 s, `CLAUDE_TOPIC_NET_WAIT`),
  fails closed (logs and proceeds on timeout). With rotation gone, nothing else restarts a topic that came
  up before the network and stayed alive with Remote Control off: `Restart=always` only sees a process
  that exits, and the old boot unit was, by accident, the late-boot retry that hid this. It is a
  readiness gate ("does the API host answer at all"), never a reachability check.
- **`claude-topic rotate-all --agent <user>`**: rotate another fleet agent's topics from any topic that
  still answers, by delegating to the target's own `systemctl --user` under the target's uid with a
  clean environment (`XDG_RUNTIME_DIR`, `DBUS_SESSION_BUS_ADDRESS` unset, `HOME` from passwd). Refuses a
  user outside the roster and any dormant agent (`fleet-dormant`), and needs root or passwordless sudo —
  it refuses rather than half-rotating and reporting success. Written in the reference deployment on
  2026-08-30 for exactly the day this release makes rarer; ported because a fleet-wide dead-bridge day is
  still possible and a hand-written `runuser` incantation is how it used to be recovered.

### Fixed

- **`agentic-divergence-check` measures `CLAUDE.md` as the runtime sees it.** Block-level HTML comments
  are stripped before injection, so counting them reported an overage that did not exist and pushed
  people into trimming real content to clear it; the reference scan strips them for the same reason — a
  path named only in a maintainer note is not a claim the agent can act on. Fixed in the reference
  deployment on 2026-08-25 and never propagated; found by this release's diff, which is what the release
  procedure exists for.

### Docs

- `docs/runtime.md`: the "after a reboot" section rewritten around resume, `fork`, the network wait, the
  runtime dependency and the uncovered failure shape; bring-up recap updated. `docs/portability.md`: the
  rotation digest is now written only when someone runs `rotate-all`. `templates/infra/README.md`: unit
  row removed. `manage-agents` (skill and its ops reference): verbs and the post-reboot procedure.
  Template hygiene: one reference-deployment name that had survived in `templates/infra/fleet-dormant`.

### Left private on purpose

- `install-host-services` in the reference deployment installs an `n8n-backup` timer and resolves its
  workspace path from a fixed org; both are deployment-specific and stay out of the template.

## [0.9.0] — 2026-09-10 — A console is yours to build; here is the pattern and the trap that nearly shipped

The reference deployment built a tailnet-only web console for its fleet. **Its code is deliberately
not in this repo** — the reasoning is in the new doc, and it is the same reasoning as `app-layer.md`:
a console encodes one operator's stack, and a root-privileged web app with a dependency tree would
contradict the "no extra always-on gateway to keep patched" line this repo leads with. What crosses
is the framework-level verb it needed, and everything that was learned building it.

### Added

- **`claude-topic list --json`** (`templates/infra/bin/claude-topic`). One JSON document for machine
  consumers: every `status --porcelain` field per topic, joined to the live process status the
  runtime reports (`busy` / `idle` / `waiting` and what it is waiting for), plus any session of that
  user with no topic unit under `other_sessions`. The join is the point: the runtime knows sessions
  by pid and by a display name it invents, which matches neither the topic key nor the registry
  name — the one fact both sides share is that `/proc/<pid>/cgroup` names the unit the process runs
  in. A missing or broken `claude agents` yields `status: unknown` plus a `warning`, never a silent
  `idle`; proved against three fixtures (binary absent, bogus pid, non-JSON output). `other_sessions`
  publishes **both** ids, because `claude stop|rm` take the runtime's short id and answer
  `No job matching …` if handed the session UUID — a real bug in the reference deployment's console,
  found in its own action log.
- **[`docs/console.md`](docs/console.md)** — the pattern, documented not templated: what a console is
  for, the identity model on a tailnet, the verb discipline (call the CLI you already have; a missing
  verb is a missing verb), background jobs for long commands, confirmations that state what is lost,
  and how to verify a page a headless browser is not allowed to reach. Listed in `docs/README.md`,
  and the README says plainly that the code is absent on purpose.

### Security

- **Documented, with its reproduction: a tailnet identity header is not an authentication check on a
  multi-user box.** Tailscale Serve adds `Tailscale-User-Login` and strips client copies, but it
  proxies to loopback — so any local process, including an unprivileged agent that ingests untrusted
  content, can present the same header and be indistinguishable from the operator. Ask the kernel
  instead: the process that owns the socket resolves the client's uid (`/proc/net/tcp`, or the
  Tailscale local API). No header is a refusal, never "local, therefore allowed".
- **And the trap that nearly shipped, because the lesson generalises.** The Node adapter the console
  was built on emits two servers: the handler the custom wrapper imports, and the adapter's own
  standalone server. Both run the same identity hook; only one owns the socket. The standalone one
  binds `0.0.0.0` by default and forwards client headers untouched — so the uid the app read was
  whatever the caller typed. It sat unused in the installed tree on a host with a public IP; started
  by hand, an unprivileged local user with two forged headers got a `200`. Nothing ran it, so nothing
  was breached, and the application code was correct throughout: the hole was a second path to it.
  The fixes are in the doc — a per-process token the wrapper mints and stamps, checked before
  anything else, plus not shipping the other entry point at all. The general rule: when a check
  depends on owning the socket, make it structurally impossible to reach the app without having done
  it.

### Changed

- **De-identification and release-hygiene fixes the pre-tag checklist is supposed to catch, and had
  not.** Four comments across `templates/infra/bin/claude-topic`,
  `templates/infra/bin/claude-topic-session-hook` and
  `templates/infra/scripts/agentic-divergence-check` still named the reference deployment's agents
  and its owner; placeholders now, per CONTRIBUTING ground rule 1. And `0.8.9` and `0.8.10` shipped
  without their CHANGELOG link definitions, so those two versions' links did not resolve — added,
  along with this one. The checklist itself is fine; it was run by eye. Both were found by running
  it mechanically this time, which is the only way it fires.

## [0.8.10] — 2026-09-06 — A budget you raise whenever it stings is not measuring anything

### Changed

- **The always-on context budget is retired; the divergence check now asserts the runtime's own read
  limit on the auto-memory index.** A total budget over `CLAUDE.md` + its `@`-imports + the index
  derived from nothing on disk: in the reference deployment it was set at 20,000 bytes, then 30,000,
  then 40,000 within three days, moved each time it stung, and it watched a number with no loss
  attached. Measured on the same box, it would have fired about eight times before the one limit that
  actually costs you something — the runtime loads only the first 200 lines or 25 KB of `MEMORY.md`
  at session start and **silently drops the rest**, so a memory past that point is already invisible
  to recall. Worse, its remedy said to shorten the index, which is the recall surface. Now:
  `MEMIDX_MAX_BYTES` / `MEMIDX_MAX_LINES` drift on breach, an `[info]` line past 80%, and the full
  total still prints every run because the trend is the signal. These are vendor constants, not
  derived ones — the one deliberate exception to
  [`decisions`' derive-the-expectation rule](docs/divergence-check.md) — so the script pins the docs
  URL and the date they were read, and takes 25 KB as 25,000 so a stale reading fails towards firing
  early rather than towards silence. Proven against lowered thresholds before shipping: silent at the
  defaults, drift at 10,000 bytes and at 50 lines, `[info]` at 16,000.
- **`agent-audit`'s memory pass gains the two growth steps, and the cross-tier checks from the
  reference deployment's 2026-09-03 pass.** What keeps the index under the runtime's limit is this
  pass, with a human reading the diff — never a threshold, and never the session that happened to
  notice the number. The steps: retire dead episodic index lines (the *line* goes, the memory file
  stays, so a future session can still `grep` for it) and reduce curated bullets to verdict + pointer
  wherever the bullet already names the decision record holding its reasoning. On the reference agent
  13 of 79 index lines were dead episodic notes, and the curated file had grown 2.4× in fifteen days
  by carrying reasoning that a named record already held. The same pass also picks up the checks that
  had not been ported: whether the two tiers *agree* rather than merely not duplicating, and ordering
  present-state re-verification by the frontmatter `modified` field instead of file mtime — a bulk
  restore resets mtime for a whole store at once, and on the reference store 26 of 72 memories shared
  a single mtime minute.

### Fixed

- The date of the second over-trim of the reference deployment's curated memory file, in
  `agent-audit`: 2026-08-18, not 2026-08-22 — the 22nd was the *restore*. Caught by an advisor pass.

## [0.8.9] — 2026-08-30 — A restart that reports success can still have lost three days

The runtime mints sessionIds and re-keys them silently on `/clear` and on compaction. The wrapper
wrote `topics.state` only when one of its own verbs ran, so between a fork and the next invocation
the stored pointer was stale and nothing said so — and the next restart resumed the stale branch,
orphaned everything said since, and **reported success, because by its own definition it had
succeeded**. In the reference deployment: six orphaning events across two agents, the largest
losing 8.5 MB and three days. One of them was caused by a self-restart armed specifically to
demonstrate that restarting was safe; the journal recorded nothing but `Started`.

### Added

- **`claude-topic-session-hook`** — a root-owned `SessionStart` hook, installed by
  `install-host-services` and registered in each brain's `deploy/claude-settings.json`. It writes
  the state at the instant the runtime creates an id, for `startup|resume|clear|compact` — exactly
  the set that mints them. Root-owned deliberately: an agent must not be able to rewrite the record
  of where its own history lives.
- **Bridge-derived identity in `claude-topic`.** `sid_newest_on_bridge` and `bridge_of_sid` recover
  the live branch from transcripts on disk. The Remote Control bridge is the durable identity a
  sessionId is not, so *same bridge = same topic*. Derived from disk on purpose: it answers after a
  crash and at boot, when there is no live process to ask.
- **`claude-topic run` adopts.** The unattended path systemd re-enters on every restart — where the
  damage actually happened — now adopts the newest branch on the bridge when the stored pointer is
  stale. Verified counterfactually against both real incidents: it returns the branch that was
  live, where the stored pointer returned one frozen for weeks.
- **`claude-topic status --porcelain`** — field/value lines with a **computed `drift` verdict**
  (`yes` / `no` / `unknown` / `unanchored`) and `newest_on_bridge`.
- **The divergence check watches the hook**, asserting both that it is installed and that the
  agent's settings register it, and reports pointer adoptions from the last 24 hours.

### Fixed

- **`rotate-all` aborted at the first failing topic**, on the boot path. The subshell the comment
  credited with preventing exactly this does not: under `errexit`, a failing `( cmd ); rc=$?` kills
  the loop before `rc` is read. One bad topic left every other one announcing a dead bridge while
  `active` and `enabled` — the outage shape the verb exists to prevent.
- **`rotate-all --dry-run` named the wrong conversation.** It printed the stored id while `rotate`
  abandoned the live one, so the preview was wrong on precisely the drifted topics that are the
  only reason to run it. Both now resolve through one helper.
- **`rotate-all` accepted only the exact string `--dry-run`** and fell through to the destructive
  path for anything else — `--dryrun` would have blanked every conversation on the box.
- **Transcripts were ordered by the timestamp they declare about themselves**, in a tree the agent
  can write. A two-line file claiming 2099 won outright and would have been `exec`'d. Ordering is
  now by mtime.
- **`remove` discarded the pointer with no record**, where `rotate` refuses to discard one it
  cannot write down.
- **The hook wrote `topics.state` without the lock** the wrapper uses for that same file.
- **The divergence check recovered the live id with a regex over prose**, then `continue`d when it
  found nothing. That regex returns empty — silently — for a stopped topic, for empty output, for
  a reworded line, and for a change of case.
- **An already-completed split was invisible.** Comparing stored against live only ever sees a
  split still in progress: two topics reported CLEAN with orphaned branches sitting on disk.

### Notes

**Do not bind a hook to a systemd `Environment=`.** The first version of this fix passed the topic
key as `Environment=TOPIC_KEY=%i`. It was wrong in both directions. Absent when needed: the units
were running from before the unit file changed, so twelve of twelve topics refused, and the
mechanism was inert for an afternoon *while being reported as verified* — the verification had run
against a throwaway topic created after the edit, with no Remote Control bridge at all, so it
exercised neither the unit path nor a bridge. Present when not wanted, which is worse: a systemd
`Environment=` is inherited by the whole process tree, so any nested `claude` fires `SessionStart`
carrying the topic's key and a foreign session id, and the hook writes that foreign id into the
topic's row. **A binding that can be absent when you need it and present when you don't is not a
binding.** The key is now derived from the bridge in the session's own transcript, which cannot
name a session that is not on that bridge.

**The hook runs detached.** `SessionStart` fires before the runtime has written the transcript —
measured: a synchronous hook exhausted its budget at 18:12:21 and the transcript was created at
18:12:21. It lost by being early. A wait long enough to win would be paid by every ordinary
`claude` run that is not a topic.

**mtime ordering is detection, not prevention.** It defeats pre-planting; a file planted just
before a restart gets mtime "now" for free. That cannot be closed at that layer — the tree belongs
to the principal it would defend against. Every adoption is therefore recorded and reported.

**This supersedes the `claude-topic` port in 0.8.8.** That release shipped the first version of
this fix — bridge derivation plus a `TOPIC_KEY`-driven hook — from the reference deployment before
the deployment had finished reviewing it. Everything above was found afterwards, by an adversarial
review and by running the mechanism against deliberately broken fixtures rather than a clean one.
If you deployed 0.8.8, the `Environment=TOPIC_KEY=%i` line it added to `claude-topic@.service` is
the one thing to remove first.

**A structurally better fix exists and was deliberately deferred**: one working directory per topic
(`WorkingDirectory=%h/.topics/%i`). The runtime derives its project directory purely from cwd, so
the key would be readable from `dirname(transcript_path)` — no bridge, no parsing, no ambiguity —
and it would delete both derivation functions outright. It needs a transcript migration and it
moves where agents' relative paths resolve, so it is a decision to take calmly rather than at the
tail end of an incident fix.

## [0.8.8] — 2026-08-30 — Four fixes the reference deployment had already made and never shipped

Divergence between this repo and the deployment it was distilled from is the design. Divergence in the
things that must not diverge — the safety logic, and the skills that shape how an agent decides — is
rot, and it had set in unnoticed in four places. Found by hand, because the propagation check that
should have caught them compares only the `infra/scripts` pairs whose raises it can parse, and says so
now.

### Fixed

- **`claude-topic restart` resumed the wrong conversation, silently.** It read the STORED session id.
  That id is written at create/restart/remember and at no other time, while the running conversation's
  id can change underneath it — a compaction, a slash command, a new chat started in the app. From
  that moment the state is stale, and the next restart resumes the OLD branch while reporting success,
  because by its own definition it succeeded. In the reference deployment that meant a three-day jump
  backwards that nobody could see from inside. `restart` now reads the live id first, always, and
  adopts it when the two disagree; the stored branch stays on disk. `agentic-divergence-check` gains
  the matching daily assertion, so the drift is visible *before* anyone restarts.
- **`fleet-brain-change` prescribed a commit recipe that commits without pushing.** The example fed the
  message by heredoc and then chained `&& git push`. `bash -c` executes each *complete* command as it
  parses, so the commit runs and only the following line fails to parse — leaving the repo
  committed-but-unpushed, which is exactly what makes an ff-only sync skip it silently and forever.
  The recipe is fixed rather than annotated, and the file gained the **Gotchas section that two places
  in it already pointed at and which did not exist**.

### Changed

- **`decision-loop` rewritten.** The shipped version justified its central step with an unsourced
  "reacting beats answering open questions 3-4x". A research pass found no controlled study behind it,
  and found the adjacent evidence pointing the other way — a written proposal measurably pulls the
  reader toward it. The skill was breaking its own rule against numbers a reader cannot check, in its
  founding line. It now carries a verifiable four-part trigger with a negative list, a **gated**
  research fan-out (1–5 sub-agents, and none at all when no external source can change the answer, with
  the mandatory brief constraints in a new `references/research-brief.md`), a premortem in place of the
  deleted claim, an independent advisor pass, the choices put as structured questions, and the record
  written in the same turn.
- **The local-addendum instruction is now conditional.** It asserted that every agent keeps one. An
  agent whose decisions all land in one shared place needs no addendum and should not grow one for
  symmetry: a thin skill overlapping an existing one degrades selection for both.
- **`agent-audit`'s Memory step was one sentence; it is now four checks.** Including the one that
  exists because a curated memory tier was over-trimmed twice by sessions following the old wording
  literally — prove a duplicate with two greps against both the mirror and the runtime store, cite
  `file:line` for each, or keep it.

### Notes

`docs/skills.md` described `decision-loop` accurately enough to catch a regression in its own rewrite:
the falsify-assumptions-early step had been dropped. A downstream description found an upstream
defect, which is the argument for keeping such descriptions specific rather than vague.

## [0.8.7] — 2026-08-27 — Skills are validated on shape, never on whether they help

`skillify`'s Validation section checked frontmatter and token count — the shape of a skill, not its
worth. Meanwhile `skills-policy.md` guardrail 8 tells a reviewer to ask "would this still earn its
place against a no-skill baseline", and gave no way to answer it. So the answer was always a guess,
and the guess always favoured keeping the skill: nobody deletes a document that looks fine.

### Added

- **`skillify` Validation now has two levels: shape and effectiveness.** Shape is the old checklist.
  Effectiveness is a procedure: 2–3 realistic test prompts, two sub-agents spawned in the same turn
  (one with the skill's path, one with no skill), same inputs, outputs compared. Three named outcomes,
  each with what it means — including that a *tie* makes a skill a deletion candidate rather than a
  rewrite candidate, which is the case a reviewer is most likely to rationalise away.
- **Triggering is tested separately from quality.** A skill can be good and never fire; the defect
  then lives in `description`, the field the harness actually matches on, not in the body. Testing
  the two together is how a description problem gets misdiagnosed as a content problem.
- **The baseline rule, stated once:** a run *with* the skill proves nothing without the run *without*
  it. When updating an existing skill the baseline is the old version — snapshot before editing.

### Notes

The with/without comparison is borrowed from Anthropic's official `skill-creator` plugin. The
reference deployment **absorbed the idea rather than installing the plugin**, and `skillify` records
why in its `Related` section so the question is not reopened as new: a third-party `SKILL.md` is
instructions a model executes, and in a fleet where one agent holds root, installing one beside our
own puts unreviewed third-party instructions in a privileged session. It would also leave two skills
competing for the same intent — the selection failure guardrail 8 exists to prevent. Ideas from
third-party skills are welcome; the files are not.

## [0.8.6] — 2026-08-25 — Voice moves to output style; a CHANGELOG a checker cannot parse is not clean

A reference-deployment change (Durin + Galadriel both moving their voice/register out of `CLAUDE.md`
prose into Claude Code's `outputStyle` mechanism) needed real support here first: `provision-agent` had
none, and the OKF frontmatter checker would have flagged the new files as violations the moment anyone
tried. Bundled with one propagation gap the new codex-propagation-check caught the same day.

### Added

- **`provision-agent` symlinks an output style, if the brain declares one.** `deploy/output-styles/<agent>.md`
  → `~/.claude/output-styles/<agent>.md`, same live-symlink treatment as `CLAUDE.md` and `skills/` —
  not the real-copy treatment `claude-settings.json` gets, because an output style carries no
  permission grant, so the F1/F3 reasoning for keeping settings from live-following the repo does not
  apply to it. Optional and non-fatal: a brain without one is skipped, not failed.
- **A third OKF frontmatter exemption: `deploy/output-styles/*.md`.** That frontmatter is Claude Code's
  own schema (`name`, `description`, `keep-coding-instructions`), not OKF's, parsed live by the harness
  the moment the file is written — same reasoning as the existing `CLAUDE.md` exemption. Documented in
  `knowledge-governance-workflow/SKILL.md`; `agentic-divergence-check` now skips the whole
  `output-styles/` directory during its frontmatter walk, the same way it already skips `auto/`.
- `deploy/README.md` in the agent template documents the new optional `output-styles/<agent>.md` file
  alongside the existing `claude-settings.json` row.

### Fixed

- **Ported yesterday's guard, one day late.** `codex-propagation-check` compares the set of conditions
  each script refuses to pass and found this repo had not carried a guard added to the reference
  deployment the day before: a `CHANGELOG.md` that exists but yields no parseable version head is
  cannot-tell, not nothing-to-report. An absent tag legitimately means "this repo does not tag"; an
  unparseable present file does not. That is the whole point of the check the guard belongs to.

## [0.8.5] — 2026-08-25 — The lint shipped yesterday certified fail-opens as safe

0.8.4 shipped `failopen-lint` and said the number it reports is the point. An independent review of
that release found the lint was **exempting the shape it exists to find**, and had already retired two
real fail-opens from the backlog it was measuring. If you took 0.8.4, take this.

### Fixed — the lint itself

- **`&&` must never exempt.** The `HANDLED` pattern accepted `&& drift` alongside `|| drift`. They are
  opposites: `cmd || drift` reports on the failure branch, while `[ -n "$x" ] && drift` reports only on
  non-empty — and *empty is exactly what a failed command produces*. A three-line fixture containing
  nothing but the unsafe shape was reported "1 explained, 0 UNEXPLAINED", exit 0. A lint that blesses
  its own quarry is worse than no lint: the number shrinks and gets trusted. Only `||` exempts now, and
  the reference deployment's honest count went back from 25 to 30.

### Fixed — the two it had hidden, plus three of the same family

- **A repo whose `git status` fails read as clean**, in the strict-clean assertion whose job is
  catching root-installed code left local-only. `porcelain="$(git status --porcelain 2>/dev/null)"`
  followed by `[ -n "$porcelain" ] && drift`. The same shape had been fixed fifteen lines above in
  0.8.4 and was invisible here because the loosened lint had just excused it.
- **An unwalkable tree read as "no dangling symlinks."**
- **`${UPDATE_HC_URL:?…}` exits 1, and the drift-check unit sets `SuccessExitStatus=1`** — so the guard
  documented as FATAL was recorded by systemd as a *successful run* for its likeliest trigger, someone
  editing the env file. The missing-file branch exits 2 and was genuinely fatal; the unset-variable
  branch was not. The `:?` idiom is correct in the monitor script, which has no such setting, and was
  copied across a different contract. Now an explicit `exit 2`.
- **`memory-mirror` gained a new instance of the class 0.8.4 fixed in it.** A failed
  `git show HEAD~1:memory/auto` also yields an empty pipeline and therefore `0`, indistinguishable from
  "the previous commit held no memories" — silently disabling the drop guard and making the
  `''|unknown` case arm dead code. It now asks whether git could answer before counting.
- **`|| echo 0` survived in `install-host-services` and `provision-agent`**, in the guards that refuse
  to install unreviewed root-owned code from an unpushed repo. A failed `rev-list` read as "nothing
  unpushed". Both now fail the guard.

### The lesson worth more than the patches

0.8.3 closed three fail-opens by hand. 0.8.4 found six more and built a lint because hand-enumeration
does not converge. 0.8.5 exists because **the lint was written by the same author, in the same pass,
and inherited the same blind spot** — and the only thing that caught it was an independent reviewer
running a deliberately broken fixture through it. A tool that measures your work is still your work.
Point someone else's fixture at it.

## [0.8.4] — 2026-08-24 — Six more fail-opens, and a lint so the next six are found by a machine

0.8.3 hunted this class by hand and said a clean run proves nothing. Then a cross-cutting audit found
six more instances that had survived that very pass — including one inside the frontmatter checker
itself. The lesson is not "look harder next time": **enumerating fail-opens by reading does not
converge**, so this release ships the mechanical check first and the fixes second.

### Added

- **`scripts/failopen-lint`** — vocabulary-free, knows shell shapes and not any deployment's nouns.
  Flags three constructs in which *I could not tell* renders as *I looked and it was fine*: `|| true`
  swallowing an exit code, `2>/dev/null` feeding a count, and a loop over a variable that may be
  empty. A line is exempt only if a comment within three lines says why empty is legitimately clean,
  or if the failure is handled on the spot with `|| drift`. Either drift, or write down why not.
  It reports a number; the number is the point, not zero.

### Fixed — fail-opens

- **Broken `apt`, `docker` or `curl` reported a patched, current box and exited 0.** A failed
  `apt list --upgradable` gave `grep -c` empty stdin, so "0 upgradable (0 security)" was
  indistinguishable from fully patched; an empty running-version or latest-release string fell
  through to the else and left the update counter at zero. Exit 0 also pings the dead-man's switch
  as OK — so the security-update detector was dead behind a green heartbeat. Both now drift.
  Proven with stub binaries exiting non-zero, old code against new, side by side.
- **A missing monitor config made every drift finding silent.** Sourcing the config file had no
  `else`, and the report ping was guarded by `[ -n "${UPDATE_HC_URL:-}" ]`. With the file absent,
  drift was printed, never delivered, and — because the unit sets `SuccessExitStatus=1` — the unit
  did not even look failed. The sibling monitor script had guarded its own URL this way since it was
  written. Now fatal, exit 2. Delivery outcome is also reported, because an undelivered report used
  to be indistinguishable from a delivered one.
- **`git rev-list --count … || echo 0` made a failed query read as "in sync"**, at two call sites.
  Empty now means the command failed, and that drifts.
- **A CHANGELOG that exists but yields no parseable version head was "nothing to report".** An absent
  tag legitimately means "this repo does not tag"; an unparseable present file is cannot-tell.
- **The frontmatter checker skipped any file with no frontmatter block at all** — so carrying no
  metadata whatsoever was the one way to pass every metadata assertion. That is this checker's own
  hunted shape, sitting inside the checker. An unreadable file was also `continue`, and now drifts.
  Closing it immediately surfaced findings in **archived, read-only** repos, which no one can fix; so
  frontmatter now skips dormant brains, for the same reason the reference sweep already does. A
  permanent unactionable finding is how an alarm channel stops being read. Proven both ways.
- **The memory mirror's drop guard counted two different sets** and cried wolf on a healthy fleet:
  the current count excluded the index file, the previous count included it, so the guard fired every
  night the memory count merely held steady. On the reference deployment it held the alarm channel in
  failure for nine hours over a rename. Same line also fixed a `grep -c … || echo unknown` that
  produced a two-line string matching no case arm, erroring out with no finding and no exit code.

### Fixed — coverage

- **`install-host-services` now installs itself and `provision-agent`**, via an atomic rename rather
  than in-place `install` (overwriting a running script is how a shell reads garbage). Until now they
  were the only root-installed code that appeared in no manifest row, so the "installed matches
  source" sweep could not see them by construction. On the reference deployment the installed copy
  sat **15 days behind git**, missing the commit that stops `--enable-writers` from re-enabling a
  dormant agent's nightly writer against an archived repo — and the daily check reported zero drift
  throughout.

### Note on completeness

`failopen-lint` reports 25–29 remaining unexplained shapes in `agentic-divergence-check`, mostly
`while read` loops and their producers where an empty producer means "nothing to check" and the thing
being checked drifts elsewhere. **They are deliberately not annotated as safe.** Writing "this one is
legitimate" without verifying each is how a fail-open becomes permanent with a written blessing. The
number is a measured backlog, not a claim of completeness.

## [0.8.3] — 2026-08-23 — A guardian that cannot tell must say so

Three fail-opens in the drift checker, a memory-durability gap nothing would have reported, and a
budget that measured the cheaper half. Found by auditing the checker against deliberately broken
fixtures rather than trusting its clean runs — which is the practice this release is really about:
**a clean run never proves a check fires.**

### Fixed — fail-opens

- **PyYAML missing reported CLEAN, and deceptively.** The frontmatter validation ran twice: a verbose
  pass that printed `[DRIFT]` lines and always exited 0, and a silent pass that returned the count.
  Only the second fed the failure counter, so with PyYAML absent the log looked dirty while the exit
  code and the dead-man's-switch ping both said clean. The comment above it claimed "Fails CLOSED".
  Now one pass, reporting on a `COUNT=` line: the walk and the `type` vocabulary exist once, because
  two copies of the same logic is how they drift apart.
- **The reference check reported clean when it could not list files.** `subprocess.run` does not raise
  on a non-zero exit, so an unreadable repo returned an empty file list — indistinguishable from a
  repo with nothing wrong. It now drifts on a failed `git ls-files`, and on a repo with no `.md` at
  all. *I could not look* must never render as *I looked and it was fine*.
- **The AGENT_PATH assertion could not fail if the files were missing.** It counted the distinct
  values it found, so three missing files plus one present was one variant — "unanimous". Only the
  0-of-4 case drifted. It now asserts existence first: absence is not agreement.
- **`${VAR:-default}` became `${VAR-default}`** for the roster, workspace and strict-clean lists. An
  operator who empties one of these means empty; the `:-` form silently restores the built-in, which
  is how a deliberately cleared list becomes last month's again.

### Fixed — memory durability

- **`memory-mirror` asserted a great deal about its own execution and nothing about its result.** Two
  ways memory is lost that nothing would have noticed: a file with no line in `MEMORY.md` is invisible
  to recall (the bytes are safe and the fact is gone, which is worse than an error because it looks
  healthy), and `rsync --delete` propagates a disappearance from the store into the repo under a
  generic `[mirror]` commit nobody reads. Both now raise the exit code, which routes to the existing
  failed-unit alarm.

  **They run after the push and never abort — that ordering is the design.** The secret scan aborts
  *before* mirroring on purpose, because a secret in git cannot be un-published. This is the opposite
  case: aborting on a coverage gap would turn a findability problem into a durability outage, so the
  check would cause a worse loss than the one it prevents.

### Added

- **Dormant agents named as live actors.** The checker had no way to see the class of staleness that
  matters most after an agent is put to sleep. Names are **derived** from the roster and
  `fleet-dormant`, so waking or adding an agent needs no edit; the only literal list is a handful of
  English tense markers, which describe grammar rather than technology and therefore do not rot.
  `decisions/`, `memory/` and `archive/` are exempt — a record that cannot name a dormant agent is
  useless. On its first run in the reference deployment it found ten live references that a full day
  of manual sweeping had missed, including an access matrix still granting a revoked bot write on
  production.
- **The always-on budget now counts the runtime auto-memory index.** It watched `CLAUDE.md` plus its
  imports and ignored the index the runtime injects on every session — which lives outside the repo
  and, measured, cost more than the layer being watched. The path is derived from the agent's home,
  the threshold is `CONTEXT_BUDGET`, and the breakdown is printed on **every** run, not only on
  breach: the index grows by normal operation, so the useful signal is the trend.
- `CONF` is overridable, so the checker can be exercised without pinging the dead-man's switch.

### A note on the budget message

The first version of the breach message said "trim the memory index". That prescribes the exact way a
memory is lost: an unindexed file is unreachable. It now says to shorten the hooks, and says why
deleting a line is a loss rather than a saving. Worth stating because it is the general failure —
**a check whose remedy causes the harm it was written to prevent.**

## [0.8.2] — 2026-08-22 — Dormancy is a state the scripts have to agree on

A fleet that puts an agent to sleep needs *both* root-installed scripts to know it. In the reference
deployment they disagreed: `agentic-divergence-check` asserted a dormant agent's nightly writer is
**off**, while `install-host-services --enable-writers` enabled it for every name in the roster. On a
rebuilt box — the flag's documented use case, and the moment nobody is watching — that resurrects a
writer pushing to an archived repo: 403, failed unit, a page every night. An unattended writer turning
itself back on is exactly the blast radius a human-confirm gate exists to bound.

*(By this project's own rule a batch of correctness fixes is a minor. Shipped as a patch on the
maintainer's call; the substance is below either way.)*

### Added
- **`templates/infra/fleet-dormant`** — one Unix user per line, next to `fleet-agents`. A dormant agent
  keeps its user, clones and roster entry (removing it would leave an unswept home nothing looks at),
  so dormancy needs its own declaration rather than an absence. Read by the installer *and* the drift
  check, which is the point of having a file instead of a literal in one script.
- **The dormant-brain bail-out in `templates/infra/scripts/agentic-divergence-check`**, which had
  landed in the reference implementation and not here. A dormant brain is a frozen snapshot: its prose
  points at a world that moved on, and fixing references in a repo nobody may write buys nothing.
  Everything before the bail-out still applies — including that its `CLAUDE.md` must say DORMANT.

### Fixed
- **`install-host-services --enable-writers` now skips dormant agents.** Two details found by testing
  fixtures rather than reading the code, both in the new code: a `fleet-dormant` containing only
  comments made `grep` exit 1 and, under `set -euo pipefail`, aborted the whole installer — and an
  empty list is the normal state; and resolving it with `${VAR:-default}` meant a deliberately emptied
  file silently fell back to a hardcoded list. The file is authoritative **when it exists, empty
  included**; only a missing file uses a built-in, and it says so.
- **`README_AGENT.md` claimed `owner-profile.md` is "loaded every session".** It is not — only
  `CLAUDE.md` is auto-loaded. This is the precise false claim that release 0.7.0 existed to eliminate
  (every `SOUL.md` asserted it in its own frontmatter and it was false the day it was written),
  reintroduced in the one document a new adopter follows literally.
- **`docs/architecture.md` had two bullets for `CLAUDE.md`**, the second reading "the single runtime
  bootstrap … that points to **them**" — a dangling referent left by deleting `SOUL.md` and
  `OPERATING.md`.
- **The prerequisites omitted `python3-yaml`.** `apt install python3` does not provide PyYAML, and
  without it the frontmatter validation cannot run — so a new adopter's very first check reports a
  drift finding per brain. (The deeper issue, that this path reports CLEAN instead of failing closed,
  is a known open item and not fixed here.)
- **`app-layer.md` said the secret store is "backed up off the box, regularly"** while
  `reference-architecture.md` says plainly that an off-box export is "the documented open item — not
  yet the achieved state". Two pages of one repo disagreeing on a security fact, with the optimistic
  one being what an adopter reads while planning recovery. Aligned to the honest version.
- **`runbooks/` was still listed as part of the shared governance repo in three places**, abolished in
  0.7.0 — a claim the repo already contradicted in `templates/root-agent-skills/README.md`
  ("That directory is gone").
- **`docs/divergence-check.md` described the timer assertion in the direction that inverts for dormant
  agents**, and `DORMANT_AGENTS` appeared nowhere in the documentation.
- Reference-architecture and app-layer now describe **two** active agents and the unprivileged build
  user that runs the npm toolchain, matching what the reference deployment actually does since its
  dev-agent was folded into its root-agent.

## [0.8.1] — 2026-08-18 — Take the ladder, not the plugin

Coding agents over-build. That is not a controversial claim, and a viral MIT-licensed plugin —
[ponytail](https://github.com/DietrichGebert/ponytail), 104k stars in two months — packages a good
correction for it: a seven-rung ladder you climb before writing code, stopping at the first rung that
holds. The correction is worth having. The **packaging** is not, and that gap is the whole point of this
release: **an agent brain takes on prose, not dependencies.**

### Added
- **A `Build discipline` section in the agent template**
  ([`templates/kb-agent-template/CLAUDE.md`](templates/kb-agent-template/CLAUDE.md)), marked for
  deletion on agents that do not build — it earns its ~350 tokens only where the agent writes code.
  Seven rungs: does this need to exist at all, is it already in these repos, stdlib, native platform
  feature, already-installed dependency, one line, and only then the minimum that works. Plus the two
  rules that keep it from becoming a licence to be careless — the ladder runs **after** you understand
  the problem, never instead of it, and it never simplifies away trust-boundary validation, error
  handling that prevents data loss, security or accessibility.
- **[`app-layer.md`](docs/app-layer.md) records why the ladder is copied and the plugin is not.** Three
  reasons, each of which generalizes well past this one plugin:
  - its hooks execute `node` at `SessionStart`, `SubagentStart` and `UserPromptSubmit`, with the
    agent's own privileges, updated through a plugin marketplace nobody on your side reviews — on a box
    where one agent holds sudo, that is a standing code-execution channel into the privileged context;
  - its `SubagentStart` hook ships with **no matcher**, so "at most three short lines, no essays" lands
    in code-review, audit and security subagents too, and a reviewer told to be brief reports fewer
    findings;
  - the advertised token saving does not survive independent measurement — roughly −10% with an
    interval that touches zero, against −20% advertised — which matters precisely because the saving is
    the reason most people install it.

The mechanism for this was already here: one always-on contract file, per agent, since 0.7.0. What was
missing was the worked example of using it to absorb a third-party idea **without** taking on the third
party. That is the shape worth repeating: read the plugin, keep the judgement, leave the hooks.

## [0.8.0] — 2026-08-16 — The capability was already there; nobody had told the agents

A framework can ship a capability and still not deliver it. The `claude-topic` wrapper has been
root-owned, installed for every agent, and scoped to the caller's own brain repo since long before this
release — any agent could always manage its own sessions. But only the privileged agent's
`manage-agents` documented it, so in the reference deployment the unprivileged agents never reached for
it, and every "create me a topic" went through root. **The gap was not permission. It was knowing.**

### Added
- **[`topic-management`](templates/kb-agent-shared/skills/topic-management/SKILL.md)** — the sixth
  fleet-common skill. Each agent manages **its own** topic sessions; cross-agent work goes to the
  privileged agent. That split is enforced by the wrapper itself, not by convention: it resolves
  `kb-agent-*-$(id -un)`, so an agent cannot address another's topics even by accident.

  The skill exists for the judgement around the commands, not the commands:

  - **The wrapper has no self-guard**, and this is the finding that motivated writing it down. Nothing
    stops an agent from stopping or removing the very topic its session runs in — and the process
    executing the command is the one being killed. For `remove` it can die *after* disabling the unit
    and *before* committing the registry. The check is one line, and it belongs in the reader's head
    before any mutating verb: `sed -n 's|.*/claude-topic@\([^/]*\)\.service.*|\1|p' /proc/self/cgroup`.
  - **`remove` is a human-confirm gate; `stop` is usually what was meant.** Removal leaves the
    transcript on disk but nothing resumes it — practically, the conversation is gone.
  - **A new topic is a permanently-on session**, reachable from the web and mobile apps and restarted
    on boot, costing context and money continuously rather than per use. Say that out loud before
    creating one.

  Note what this release does **not** do: it adds no code, no privilege, and no new surface. An
  injection into an unprivileged agent's session could already have run the wrapper — the binary was
  always there and always executable. Documentation that only the root agent holds is not a security
  boundary; it is just a bottleneck that looks like one.

### Fixed
- **`manage-agents` carried a second, drifted description of the same wrapper.** Its command list had
  fallen behind the tool it documents — missing `remove`, `urls`, `rotate` and `rotate-all`. Two
  descriptions of one mechanism drift; there is now one, in the shared skill, and the root-agent skill
  keeps only what is genuinely privileged: reaching *another* agent's topics by becoming that agent.
- **Two silent-emptiness traps recorded** in `manage-agents`, both of which returned success while
  showing nothing on the reference deployment. Running the wrapper as another agent needs **both** `-H`
  (or `$HOME` resolves to the caller's, finding the wrong brain repo or none) **and**
  `XDG_RUNTIME_DIR` (or the target's systemd user manager is unreachable). And a shell glob under
  `sudo` — `sudo ls /home/<AGENT>/.config/systemd/user/*.target.wants/` — is expanded by *your* shell
  before sudo runs, so an unreadable directory yields no match at all, which reads as "nothing is
  enabled" when in fact everything is.

## [0.7.2] — 2026-08-16 — Measure the context before you optimize it

0.7.0 fixed a layer that was never loaded. This release is about the opposite mistake: **spending
effort on the layer that loads but barely weighs anything**, while the real cost sits somewhere nobody
was looking.

### Added
- **[`docs/context-budget.md`](docs/context-budget.md)** — what a session actually loads, measured on
  the reference deployment rather than estimated, with the method to re-measure it yourself.

  The headline: **your own content is 11–20% of the budget.** The agent contract, the memory index and
  the skill listings together came to ~4,200 tokens of a ~38,000-token session. An aggressive rewrite
  of every contract would have recovered ~1,000 tokens; two configuration changes recovered ~15,000.

  The surprise that pays for the page: **MCP tool *schemas* are deferred, tool *names* are not.** Every
  configured server's full tool list is always-on at ~16 tokens per tool, paid every session whether or
  not the server is touched. One ~546-tool infrastructure MCP measured **8,824 tokens — 23% of an
  entire session**. A single built-in tool (`Workflow`) measured ~4,900 on its own, more than that
  agent's contract and memory index combined.

  Also documented: a *failed* MCP server costs no context but still attempts a connection every
  session; two servers exposing identically-named tools is a selection problem (one agent here ran an
  Atlassian MCP whose 31 tools were a strict subset of a connector's 40); and `claude doctor` reports
  installation health only — nothing about context, so do not go looking there.

- **`mcp-park`** ([`templates/root-agent-skills/manage-agents/scripts/mcp-park`](templates/root-agent-skills/manage-agents/scripts/mcp-park))
  — attach or park an MCP server on demand. Moves the definition between the live config and a parked
  file, both `0600` and outside git, atomically, without printing the credentials it carries; verified
  byte-identical across a round trip. A session reads MCP config at startup, so it offers `--restart`
  and prints the reachability warning a restart now always deserves.

### Fixed
- **The `.mcp.json` in a brain repo is decorative, and the docs said otherwise.** Where the supervised
  session runs with `WorkingDirectory=%h` — cwd is the agent's *home*, not its brain repo — that file
  is out of project scope and **is never read**. It is not installed by `provision-agent` and not passed
  by the session wrapper. On the reference deployment it had drifted from reality in all three brains
  (one listed a parked server, another was missing two running ones) and nothing noticed, because
  nothing read it.

  Corrected in `docs/secrets.md`, `docs/portability.md`, both repo-shape templates and the
  `manage-agents` reference. MCP configuration now appears in portability's **not carried** table,
  where it belongs: it lives in the runtime's user-scoped config, alongside credentials, outside git.
  If you want it portable, pass it explicitly with `--mcp-config` from the supervising unit — and then
  check it, rather than assuming a file in a repo is doing something.

- `skills-policy.md` extends its shadowing guardrail to MCP tools, which suffer it worse: unlike a
  skill, every tool name is always-on.

## [0.7.1] — 2026-08-11 — One contract, one index, and a shipped broken link

0.7.0 consolidated the *always-on* layer and left the *governance* layer alone. An independent
fresh-context audit of the reference implementation found what that omission cost, and every finding
had already propagated here. Nothing in this release is behavioural: it is duplication removed,
indexes made honest, and one contract that contradicted itself.

**The frontmatter contract shipped in three places.** `skills/knowledge-governance-workflow/SKILL.md`,
`kb-agent-shared/README.md`, and `kb-agent-shared/templates/README.md` each carried a copy. Only the
first is asserted by `agentic-divergence-check`; both others had drifted back to the pre-consolidation
required set (`type` + `title` + `status` + `timestamp`) and asked for a `type` that was "concept kind,
lowercase" with **no vocabulary at all** — the precise drift 0.7.0's closed nine-value list exists to
prevent. They are also the two files a new document is scaffolded against, so they were the copies
that reproduced. Both now point at the skill, which states outright that it is the only copy and that
anything else must link rather than restate.

**`knowledge-governance-workflow` contradicted itself on `type: skill`.** The vocabulary table scoped
it to `skills/<name>/SKILL.md`; the Validation checklist said "`skill` under any `skills/` folder";
the Related section said "anything under `skills/`". Under the broader reading, every skill's own
`references/*.md` is a violation — which would make progressive disclosure, the thing that keeps a
`SKILL.md` small, non-conformant by construction. Now scoped to the file in all three places, with
the `reference` row saying so explicitly. Recorded alongside it: the checker asserts the vocabulary
and **not** location, so the two rules in that checklist have different teeth — one fails a run, the
other is honour-system. A contract that does not say which of its rules are enforced invites you to
trust the wrong half.

**A broken index shipped to anyone who cloned this.** `kb-agent-shared/reference/README.md` indexed
exactly one file, `claude-code-runtime.md`, which was never shipped here at all — so `reference/`
arrived as a directory whose only content was a README pointing at nothing. The folder is removed.
Stable background material belongs at the root (`owner-profile.md`); the `reference` type keeps its
place in the vocabulary.

**Removed:**
- `kb-agent-shared/policies/operating-principles.md` — 15 principles with no mechanism, referenced by
  nothing, each already binding in a policy, a decision record, a skill, or each README's own
  Maintenance Rule. Its own principle 14 ("keep folder READMEs current") was being broken by three
  READMEs at once, which is the clearest statement available of what an unmechanised principle is
  worth. The one principle with no other home — weigh licensing, maintainability, portability and fit
  before adopting a tool — survives as `decision-loop` step 8, where a real decision passes through it.
- `kb-agent-shared/templates/index.md` — a second index of an already-indexed directory, described by
  its own sibling README as "historical/secondary" and typed with a value outside the vocabulary.
- `kb-agent-shared/reference/` — see above.

**Indexes that were lying:**
- `kb-agent-shared/README.md` and `index.md` both omitted `skills/`. That is the one directory whose
  contents reach every agent's context — including the privileged agent's — through kb-sync, without
  review. Of everything a navigation map can forget, it is the worst choice. Added to both, labelled
  with why it matters.
- `kb-agent-shared/README.md` listed `CLAUDE.md` **twice** in the agent-repo shape, one line still
  calling it a "bootstrap pointer" — a half-applied 0.7.0 edit shipped as the canonical diagram of the
  layout 0.7.0 introduced. It also omitted `deploy/`, the Tier-3 payload. Both fixed, with per-line
  comments so the diagram now explains itself.
- `kb-agent-shared/skills/README.md` still described `agent-audit` as auditing "SOUL, OPERATING,
  memory" — concepts 0.7.0 abolished, in the description of the skill whose job is catching exactly
  this.
- `kb-agent-shared/policies/README.md` typed three rows with invented values (`approval-policy`,
  `memory-policy`, `operating-principles`). Invisible to the checker, which parses frontmatter and not
  prose tables — a reminder that a closed vocabulary only closes where something reads.
- `docs/divergence-check.md` claimed the check verifies "the adapter actually loads SOUL + OPERATING +
  `shared/owner-profile.md`" — inside the same bullet that says no `SOUL.md`/`OPERATING.md` may
  survive. It named a mechanism 0.7.0 dropped and a check that never existed in any version. Replaced
  with what the check actually asserts about frontmatter, including that it fails closed when PyYAML
  is missing and that it never checks `type` against location.

**Upgrading:** delete the three paths above from your `kb-agent-shared`, and if you have restated the
frontmatter contract in a README of your own, replace it with a link. No script, unit file, or brain
layout changes.

## [0.7.0] — 2026-08-07 — One always-on file, because only one file was ever loaded

**Breaking for the brain layout.** `SOUL.md` and `OPERATING.md` are gone. Each agent has one always-on
file, `CLAUDE.md`, carrying identity and voice, scope and delegation, the untrusted-content directive,
the human-confirm gates, the autonomous-OK list, the threat model and the safety invariants.

### Why

The v2 split (0.5.0) divided identity by *durability*: `SOUL.md` for who the agent is, `OPERATING.md`
for what it does, `CLAUDE.md` a thin pointer at both. The reasoning was sound. The behaviour was not
what anyone assumed.

An audit of the reference deployment traced the loading path and found there is none. No `@`-import, no
hook, no `~/.claude/CLAUDE.md`, no `--append-system-prompt`, nothing in the topic unit. **`CLAUDE.md` is
the only file the runtime loads by itself** (plus each skill's `name`/`description`, via the
`~/.claude/skills` whole-directory symlink). The other two entered context only when the model chose to
obey an instruction telling it to read them. Measured on that deployment's own transcripts, over
substantial sessions:

| agent | read `SOUL.md` | read `OPERATING.md` |
|---|---|---|
| root agent | 37% | 54% |
| CoS agent | 16% | 22% |
| dev agent | 47% | 53% |

Meanwhile **45–70% of each `OPERATING.md` was content that must bind before the agent knows to go
looking**: the confirm gates, the threat model, the delegation map, the never-commit-secrets invariant,
and — for the privileged agent — the fact that it is effectively root. The brakes were out of context in
the majority of sessions. Every `SOUL.md` even asserted `Loaded every session alongside OPERATING.md` in
its own frontmatter, which was false the day it was written.

**The general lesson, which outlives this framework: a layer that loads only by instruction is not a
layer, it is a suggestion.** If a rule must hold, it belongs in the file the runtime reads by itself.
Splitting by durability is a good instinct for authoring and a bad one for loading — git already records
what changes rarely and what changes often, for free, without a second file to keep in sync.

Size is not the constraint people assume. Verified against Claude Code 2.1.224: a `CLAUDE.md` is skipped
only above **4 MiB**, with a soft threshold at **40k characters**. A complete single-file contract runs
8–12 KB. The real ceiling is attention, so 0.7.0 budgets **20 KB** and the drift checker enforces it.

### Migrating from 0.6.x

1. Fold `SOUL.md` and `OPERATING.md` into `CLAUDE.md`. Keep everything that must bind before the agent
   knows to look; move the rest — link lists, path mechanics, historical asides — into a skill or drop it.
2. Delete both files. Git holds them.
3. Update the drift checker (shipped here) — it now asserts the one file exists, carries the gates, the
   untrusted-content rule and the autonomous-OK list, and stays under 20 KB, and reports a surviving
   `SOUL.md`/`OPERATING.md` as drift.
4. If you genuinely need a second file, use `@`-imports (they resolve, to depth 5) rather than an
   instruction telling the model to go read something.

### Also removed, for the same reason

- **`runbooks/` is abolished.** The runtime discovers skills and discovers nothing else, so a procedure
  filed anywhere else is reachable only if some already-loaded text happens to name its path — which,
  measured, one skill in nine ever did. Depth belongs in a skill's own `references/`. The framework's
  privileged procedures now ship as **`templates/root-agent-skills/`** (manage-agents, patch-management,
  fleet-brain-change, fleet-monitoring), to be copied into whichever agent you make privileged — not into
  the shared layer, where every agent would carry a lifecycle procedure only one may run.
- **`skills-archive/` is abolished.** Retire a skill with a banner or delete it; git holds the reasoning.
  In the reference deployment the archive directory had accumulated six live references to an archived
  skill, three with broken paths, while its own registry still listed it as active.
- **`memory/episodic/` is dropped.** Specified since 0.2.0, instantiated by one agent, abandoned after
  four weeks, and referenced by five repos including one describing a directory that never existed. The
  runtime records incidents by itself and the nightly mirror carries them.

### Governance

- **`policies/skills-policy.md` is now the single source of truth for skill format.** It records what
  the runtime *actually* enforces (verified in the binary): skills must be directories containing
  `SKILL.md` — a bare `.md` is discarded before it is read; **the invocable name is the directory name**,
  not frontmatter `name`; `name` and `description` are optional to the runtime and required by us; 128 KB
  cap. The status enum is settled at four values (`active | draft | superseded | archived`) — it was
  three in some documents and four in others, while a shipped skill used `draft`.
- **The OKF `type` vocabulary is closed** at 9 values, down from 21 observed — and, unlike a rule that is merely written down, it is now asserted by the drift checker. One deployment had reached
  seven different types for "README of a folder", and a 16/12 split between `decision` and
  `decision-record` with no rule distinguishing them.
- **Two OKF exemptions are finally written down**: `CLAUDE.md` (a runtime artefact — frontmatter there is
  noise) and `memory/auto/**` (byte-identical machine mirrors whose own writer emits unquoted colons).
  Without them, 31% of a conformant fleet "violated" a rule never meant to reach it.
- **`agentic-divergence-check` validates YAML frontmatter**, with those two exemptions, failing closed if
  PyYAML is absent. The governance had required parseable frontmatter since 0.4.x and nothing checked it.
- **Dormant agents are held to a dormant contract**: the untrusted-content rule and an unmissable dormancy
  statement, not gates and an autonomous-OK list describing work they must not do.


### Fixed after release (same day)

An adversarial audit of the 0.7.0 migration found the same defect **25 times**, always the same shape:
**a concept abolished in the file that defines it, and left standing in every file that references
it.** Root cause of the misses: in that environment `grep` was a shell function wrapping `ugrep` with
`--ignore-files`, under-reporting by ~5×. Worth knowing if you audit your own migration.

The corrections, all shipped under this version:
- `bootstrap.md` still instructed every agent to read `SOUL.md` and `OPERATING.md` — item 4 in every
  read list, so the most-read stale instruction in the fleet.
- `skillify` and `docs/skills.md` still taught `skills-archive/`, contradicting the policy the same
  release declared authoritative — in the skill an agent invokes to retire a skill.
- `agent-audit` was half-migrated: step 1 loaded `CLAUDE.md` while passes 2 and 3 were still titled
  *SOUL* and *OPERATING*. That skill is the mechanism that would otherwise catch the rest of this list.
- The closed `type` vocabulary was **declared and not applied**: 36 files still carried retired values,
  including every `decision-record` the doc claimed had been consolidated. Now applied — and asserted
  by the drift checker, because a vocabulary nothing checks is a preference.
- `templates/kb-agent-shared/policies/github-access-policy.md` gave **write on the shared governance
  layer to the most injection-exposed agent**, then two paragraphs later asserted the opposite. The
  matrix now matches its own reasoning: the least-exposed principal holds that write.
- The public checker's frontmatter assertion on the governance layer was **dead code** — it gated on
  the roster's first line, which is a comment, so it never ran and reported clean.
- The public checker was missing the CHANGELOG-vs-tag and `@`-import-budget assertions.
- The seed template told a new agent three false things, including that its distilled memory is
  "loaded every session" while the README beside it said the opposite.
- Internal deployment names had survived under `templates/`, against `CONTRIBUTING.md`'s own rule.

### Added after release
- **`@`-imports count toward the always-on budget**, and an import resolving *outside* the project root
  is reported as drift: it hits Claude Code's external-includes approval gate, which a non-interactive
  supervised session cannot answer — so it would silently fail to load, with no error anywhere.
  Verified empirically: an in-tree `@memory/distilled-memory.md` inlines (839 tokens measured, and the
  model can quote the file with all tools denied); resolution is relative to the **resolved** path of
  `CLAUDE.md`, i.e. the repo root, not `~`.

## [0.6.8] — 2026-08-07 — Two checks that were nagging about the wrong thing

Applying 0.6.7's own findings to the reference deployment made the drift checker start reporting
daily — which is how both of these surfaced. A check that cries wolf is worse than no check, because
the fleet learns to skim past it.

### Fixed
- **`agentic-divergence-check` reported `claude-topic-rotate-on-boot.service` as undeclared drift for
  every agent, every day.** The "user unit enabled but not declared in `deploy/`" rule already
  excluded `claude-topic@` — provision-agent installs it from infra, so it is *fleet code, not
  per-agent config*, and its absence from `deploy/` is correct rather than drift. The rotate-on-boot
  unit is the same class; it landed in 0.6.5 and the exclusion was never extended. Every deployment
  running 0.6.5+ has been getting this false positive once per agent per day.
- **The memory-mirror assertion had no concept of a dormant agent.** It required the timer enabled
  for every agent in the roster — correct for a live agent, wrong for a retired one whose brain repo
  is archived and can no longer accept a push. Switching that timer off then made the *checker* nag
  nightly instead, trading one daily alarm for another. New **`DORMANT_AGENTS`** list inverts the
  assertion for those agents: the mirror must be **off**, so accidentally re-enabling it is caught
  too. Declarative on purpose — dormancy is a decision no code can infer from the filesystem, and the
  tempting alternative (reading a `DORMANT` banner out of the agent's own `CLAUDE.md`) would let
  untrusted repo content decide what the fleet checks.

Both branches were verified against deliberately-broken fixtures rather than a clean run, per this
file's own standing rule: a check that never fires looks exactly like a check that passes.

## [0.6.7] — 2026-08-07 — The docs catch up with the code

A fleet-wide audit of the reference deployment read the docs against the running system. The code was
fine; the prose had fallen behind it in ways that would mislead an adopter, and one template shipped a
violation of a rule the framework had just introduced.

### Fixed
- **`templates/kb-agent-template/OPERATING.md` shipped the duplication 0.6.6 abolished.** Its
  *Source of Truth & Bootstrap* section still carried a full numbered read order — with repo-relative
  paths, and a step 2 pointing at itself — so every newly instantiated agent started life in violation
  of the one-place rule. 0.6.6 fixed `agent-template.md` and `bootstrap.md` and missed this file, which
  is the one adopters actually copy. Now it states where the read order lives and why, and the
  frontmatter no longer claims to contain it.
- **`templates/infra/scripts/provision-agent`: restored `'\''` escaping** in the rotate-on-boot warning.
  The bare quotes closed the surrounding single-quoted block; they happened to re-balance, so the script
  ran — but a security-sensitive root-run region was left open to the outer shell's word splitting.
- **`templates/kb-agent-shared/runbooks/fleet-brain-change.md` contradicted itself**: the shared-repo
  paragraph still prescribed `runuser` + piping scripts to `python3 -`, while the procedure below it
  prescribed the opposite. It now uses one form throughout, and states the shared-write choice
  explicitly instead of assuming one.

### Documentation
- **`docs/runtime.md` — the whole rotate/bridge arc was missing.** The command list omitted `rotate`,
  `rotate-all`, `urls` and `remember`; nothing mentioned `claude-topic-rotate-on-boot.service`; and the
  narrative still promised the wrapper's job was to *never lose conversation history*, which 0.6.5
  deliberately traded away. New section **"`active` is not `reachable`"** states the failure mode
  plainly: the bridge is server-side state, no local probe can see it, `restart` re-announces the dead
  bridge, only `rotate` mints a new one — and the reboot cost (every topic starts fresh) is named
  rather than buried.
- **`docs/monitoring.md`** — hysteresis is no longer described as unconditional: memory exhaustion
  alarms on first detection (0.6.4), because the second cycle may never run on a box deep into swap.
  Adds the limit the monitor cannot cover: topics `active` ≠ bridges reachable.
- **`docs/reference-architecture.md`** — the fourth agent has been dormant since 2026-08-03; the table
  said it was active and gave its scope to the wrong agent. Now records **how** an agent is retired
  (archive the brain, keep the user and the roster entry, switch off its unattended writers) as a
  reusable lesson. Also corrects "no public inbound ports": that is a property of the services you put
  behind a tunnel, not of the box — the reference deployment's own control plane listened on `0.0.0.0`,
  and a host firewall would not have helped, because Docker publishes past it.
- **`docs/portability.md`** — `topics.rotated` and `last-boot-rotation.tsv` added to the not-carried table.
- **`templates/kb-agent-shared/runbooks/agent-ops-and-portability.md`** — same rotate/bridge gap as
  `runtime.md`, in the runbook agents actually load.
- **`templates/kb-agent-template/memory/README.md`** — documents the machine-owned `auto/` tier and
  that it must not be hand-edited, plus the asymmetry that bites: mirroring is automatic, distilling
  is not.

### Added
- **`agentic-divergence-check` reports a CHANGELOG head that no tag matches.** This release exists
  because the audit found three releases (0.6.4–0.6.6) that were documented, committed and pushed but
  never tagged — invisible to `git describe`, to the releases page, and to anyone pinning a tag. The
  tree was clean and in sync, which is exactly why nothing caught it. Now the daily drift report does.

## [0.6.6] — 2026-08-06 — One place per fact

The framework mandated its own duplication. `agent-template.md` required a *Bootstrap Contract*
section inside `OPERATING.md`, while the next bullet of the same file declared `CLAUDE.md` to be **the**
bootstrap — thin, absolute paths, not restating what it points at. Every brain faithfully implemented
both halves, so the read order existed three times per agent (`CLAUDE.md`, `OPERATING.md`,
`shared/bootstrap.md`) and drifted apart, as duplicated text does.

Two bugs were riding in the duplicates, in every brain: repo-relative paths, which do not resolve from
`cwd=~` — the trap the template itself warns about two lines below the mandate — and a step ordering a
read of `CLAUDE.md`, which the harness has already loaded before the agent reads anything. A no-op,
stated three times.

### Changed
- **`agent-template.md`: no bootstrap section in `OPERATING.md`.** The read order lives in `CLAUDE.md`,
  once, with absolute paths. Adds **"The one-place rule"** — *a fact belongs in the always-loaded layer
  only if the agent cannot know to go looking for it; everything else is retrieved on demand and stated
  exactly once* — and extends it below the read order: a hard rule written verbatim in `CLAUDE.md` and
  restated at the head of its `OPERATING.md` section is two copies of one rule.
- **`agent-template.md`: `CLAUDE.md` is THE bootstrap.** The template still described it as an optional
  "~15-line adapter" for non-Claude harnesses — the superseded two-file model, and incoherent with the
  change above. Now matches how `provision-agent` actually wires it (`~/CLAUDE.md` symlink, unit sets
  `WorkingDirectory=%h`), with the `AGENTS.md` sibling demoted to the optional adapter it is.
- **`bootstrap.md`: "Bootstrap Order" replaced by a pointer.** The only non-duplicated content in that
  section — on-demand reads, no whole directories — is kept.
- **`runbooks/fleet-brain-change.md`:** prefer `sudo -u` over `sudo runuser -u` (a permission classifier
  may pass the runuser form on read-only preflight, then block it on the first write; `--noprofile
  --norc` plus an explicit PATH is what actually carries the safety property). Editing guidance moves
  from `python3 -` pipes to a guarded `head`/`sed` rebuild **with boundary assertions**, because the
  brains are live and a section can be rewritten under you between read and write.
- **`runbooks/fleet-brain-change.md`: gate `git commit` on `git add` with `&&`.** Learned expensively:
  `git add` aborts on a pathspec matching nothing and stages nothing — the trigger being a path already
  moved by `git mv`. Ungated, the commit still runs, ships with zero insertions, gets pushed, and leaves
  the real changes uncommitted in a dirty tree, which is precisely the state that makes the sync job
  skip that repo silently and forever. Both halves invisible unless you look.

### Not a token optimization
Stated in the template so it is not misread later. Measured on the reference fleet, harness 2.1.223: a
fresh session loads 19.6k of 1.0M (2%), MCP schemas deferred. There was nothing meaningful to reclaim.
The cost of three copies is that they disagree and each one looks authoritative — one had already
drifted out of agreement with its own `CLAUDE.md`, and another carried a stale delegation map naming an
agent that had been dormant for three days.

## [0.6.5] — 2026-08-06 — Stop checking, start rotating

`0.6.4` gave operators the tools to recover from a dead Remote Control bridge — `rotate` to fix
one, `urls` to find which. It left the recovery itself manual: after every reboot a human had to
open twelve URLs and judge each one. That is a chore nobody will keep doing, which makes it a
fix with a shelf life.

The obvious automation is forbidden by `0.6.4`'s own finding. A dead bridge is **not observable
from the host** — every local signal records what the session *announced*, not what the server
honours — so "detect the broken ones and heal them" reports green for exactly the failure it
exists to catch. Any check built here is a liability.

The way out is to stop trying to observe. A new conversation always mints a live bridge, so
rotating *everything* at boot is correct by construction: no check, therefore no false green.

### Added
- **`claude-topic rotate-all [--dry-run]`** — rotate every *enabled* topic in one pass. Only
  enabled units are touched: `stop` disables deliberately, and a topic someone stopped on purpose
  must not be resurrected by a reboot. Each rotate runs in a subshell so one failure cannot
  abandon the remaining topics half-done, and the command writes
  `~/.config/agent/last-boot-rotation.tsv` — key, display name, abandoned sessionId, new URL —
  refusing to rotate at all if it cannot create that digest first.
- **`claude-topic-rotate-on-boot.service`** — a `oneshot` user unit, `WantedBy`/`After=default.target`,
  that runs `rotate-all` once per boot. `TimeoutStartSec=600`, stated explicitly because
  `Type=oneshot` inherits `TimeoutStartUSec=infinity` — the same default that wedged the monitor's
  timer through the outage in `0.6.4`.
- **`provision-agent` installs and enables it** — `enable`, deliberately **not** `--now`:
  running it during provisioning would rotate the live conversations of an agent being
  *re*-provisioned. The new unit joins the dirty-worktree guard alongside the wrapper.

### The trade, stated plainly
Every topic returns from a reboot with **empty context**. History is not lost: each abandoned
sessionId is appended to `topics.rotated` before anything is discarded, transcripts are never
deleted, and the per-boot digest says where each one went. Durable knowledge belongs in the
agent's brain repo and `memory/`, not in a topic's scroll-back — and a reboot that hurts is a
signal the knowledge was in the wrong place.

Failure is bounded by design: the topic units are independent and start regardless, so a broken
`rotate-all` leaves a fleet exactly where `0.6.4` left it — up, with bridges to test by hand.
It cannot prevent topics from coming back.

### Verified
The boot path was proven before shipping, not assumed: restarting a lingering user's manager —
what actually happens at boot — activated the unit and ran it to `Result=success`,
`ExecMainStatus=0`, with start/output/finish all captured in the journal. Tested on a dormant
agent so no live conversation was spent on the experiment; the dormant agent also confirmed the
enabled-only guard, reporting `no enabled topics to rotate` and changing nothing.

## [0.6.4] — 2026-08-06 — Three green checks and a total outage

A host ran out of memory and thrashed until it was rebooted. Every topic session came back
`active` and `enabled`; eleven of twelve were permanently unreachable from the app. Three
independent monitoring layers reported healthy throughout. The framework had no way to say
otherwise, and — worse — encouraged the belief that `Restart=always` covered this.

### Added
- **`claude-topic rotate <key>`** — the recovery verb for an unreachable topic. The Remote Control
  bridge id is derived from the *resumed conversation*, so a restart re-announces the same id;
  when the server has dropped that bridge, restarting is a no-op and the topic is unreachable
  forever. `rotate` abandons the conversation and starts a fresh one, appending the abandoned
  sessionId to `topics.rotated` **before** discarding anything, so nothing becomes unaddressable.
  It waits for the new bridge and prints the URL, because the only real confirmation is a human
  opening it.
- **`claude-topic urls`** — every topic's Remote Control URL in one command. Recovering from the
  incident meant hand-parsing `~/.claude/sessions/*.json` against `/proc`; this makes the only
  honest health check a five-second operation. `status` now shows the bridge URL too.

### Changed
- **`agentic-monitor`: `TimeoutStartSec=120`.** `Type=oneshot` inherits
  `TimeoutStartUSec=infinity`, so the run that started while the host was thrashing never
  returned — no alarm, no heartbeat, timer blocked. A wedged run now dies and surfaces both as a
  failed unit and as a missed beat on the dead-man's switch.
- **Memory alarms on first detection.** The 2-cycle hysteresis is correct for flapping checks and
  wrong for memory, because the second cycle is the one that wedges. Memory sets `urgent=1`;
  every other check keeps the hysteresis.
- **Memory threshold 5% → 15%**, in the script default and `agentic-monitor.env.example`. At 5%
  the host may no longer be able to send the ping. Note the deployed env file pins this key and
  overrides the script default — changing the script alone is inert.

### Documented
- **`Restart=always` does not keep a topic reachable**, stated in `claude-topic@.service`. It
  keeps the process alive. Those are different properties and the difference was an outage.
- **Do not build a local reachability check.** Every host-visible signal records what the session
  *announced*, not what the server honours, so such a check reports green for exactly the failure
  it claims to catch. The scope limit is written into both `bin/claude-topic` and the topics check
  in `agentic-monitor`, so the gap is not "fixed" by making it invisible.

## [0.6.3] — 2026-08-02 — Guards that ran after the mutation, and guards that opened when they could not tell

v0.6.2 moved `provision-agent`'s read-only checks above its first mutation and wrote down why: *a
check that can run first must run first; only the mutation belongs late*. A second audit — plus an
independent adversarial review briefed to refute it — found that the reasoning had never crossed the
file boundary, and that three guards were weaker than they read. Every fix below was proven against a
deliberately-broken fixture, and a legitimate install was re-run each time to prove it still succeeds.

### Security
- **`install-host-services` installed six root-owned artifacts before any guard could speak.**
  `kb-sync`, `agentic-monitor` and their four systemd units were written to `/usr/local/bin` and
  `/etc/systemd/system` at the top of the script; the git guards sat two thirds of the way down. A
  guard that fires there does not prevent a bad install — it **guarantees a half-finished one**.
  Reproduced; the reference deployment still carried the evidence (an orphaned mode-0600 manifest
  temp file holding exactly those six rows, from a run that died at the old guard). Every read-only
  precondition — worktree, unpushed commits, roster-shrink — now runs at step 0 in **both**
  installers, before anything is written.
- **The dirty-worktree guard only ever looked at `bin/claude-topic`.** Uncommitted changes to
  `kb-sync`, `agentic-monitor`, `agentic-divergence-check` and `memory-mirror` installed root-owned
  with no check at all — and `kb-sync` runs as root every fifteen minutes across every agent home.
  Reproduced: injected code in `scripts/kb-sync` installed, exit 0. The check now covers everything
  the installer installs, and uses `git status --porcelain` rather than `git diff`, which exits 0
  for a path git does not track — so an **untracked** `bin/claude-topic` used to sail through too.
- **The unpushed-commits guard was skipped whenever it could not answer.** `AHEAD=$(… || echo
  unknown)` followed by `[ "$AHEAD" != unknown ]` meant a clone with no upstream — a locally created
  branch, a detached HEAD, or an infra repo not yet pushed, which is exactly the fresh-host bootstrap
  this script is for — bypassed it entirely. Reproduced: an unreviewed, unpushed wrapper installed
  fleet-wide with the guard printing `[ok]`. A missing upstream is now itself a FAIL. The correct
  shape already existed three times in this codebase (`claude-topic`'s `reg_commit`, `memory-mirror`,
  `agentic-divergence-check`): ask about `@{u}` first, treat its absence as a finding.
- **Two shipped documents taught the bypass.** `claude-topic@.service` — a file copied into *every*
  agent's home — carried an "install, as that agent's user" comment beginning with `sudo install …
  /usr/local/bin/claude-topic`: an instruction telling an unprivileged agent to root-install the
  binary every other agent executes, from its own clone, with none of these guards. `monitoring.md`
  offered the same shortcut for `agentic-monitor`, which additionally writes no manifest row. Both
  removed; `agent-ops-and-portability.md`'s hand-run provisioning block is now one `provision-agent`
  call.

### Fixed
- **An emptied roster silently switched three assertion families off.** The per-brain loop iterated
  the union of roster and discovered agents; the mirror-timer, stale-timer and supporting-repo
  sections still iterated the roster alone. With an existing-but-empty roster the checker therefore
  stopped verifying `infra` and `kb-agent-shared` entirely — including the `STRICT_CLEAN_REPOS`
  dirty-worktree assertion that backstops both installers — while simultaneously reporting all four
  live `memory-mirror@` timers as `enabled but not in the roster (stale teardown?)`, a message whose
  remedy is to **disable durable memory for the whole fleet**. Reproduced: 8 findings, 4 of them
  wrong, and nothing indicating that anything had stopped being asserted. The set is now computed
  once and used everywhere. This is the class v0.6.1 called out and fixed one section higher up.
- **`memory-mirror` picked the brain repo with `head -1`.** It is an unattended writer that
  `rsync --delete`s into the repo it picks and then commits and pushes there, so with two candidates
  (a rename left half-done) it published an agent's memory into the **wrong repo** — while
  `claude-topic`, facing the identical ambiguity, refuses to start at all. The writer is now at least
  as cautious as the launcher; `agentic-divergence-check` refuses the same ambiguity instead of
  auditing whichever repo it happened to pick.
- **Nothing verified what the manifest does *not* contain.** The installed-artifact check iterates
  rows in the manifest, so it proves "everything installed is listed" and never the reverse — which
  is how a root-owned temp file sat beside the very file that loop reads, unseen. A sweep now reports
  anything in `/usr/local/share/agentic` the manifest does not account for. Deliberately not extended
  to `/usr/local/bin`, which is shared with the rest of the system: sweeping there would flag every
  binary a host legitimately has. `install-host-services` also now `trap`s its temp manifest, so the
  leftovers stop being created in the first place.
- **`INFRA_DIR` — the checker's own root of trust — was asserted to be nothing.** It is derived from
  the manifest, i.e. from whichever clone last ran the installer, and every "installed matches
  source" comparison, the `AGENT_PATH` assertion and the per-agent unit comparison resolve through
  it. A run from a throwaway clone silently re-points all of them, after which the comparison
  compares the odd install against the odd source and agrees. v0.6.1 closed the read side of this;
  the write side stayed open. The checker now asserts that its root of trust is a clone it actually
  audits, and `docs/divergence-check.md` no longer claims the manifest's coverage "cannot drift" —
  it states precisely which direction it proves.
- A roster name with no Unix user reported `no brain repo found under /github/<org>/` — a path that
  does not exist and does not name the real problem. Same dead-`||` idiom already fixed in `kb-sync`,
  `memory-mirror` and `provision-agent`; this was the fourth copy.

## [0.6.2] — 2026-08-01 — What an end-to-end provisioning test found (and what the review of those fixes found)

v0.6.1 was reviewed but never *executed*: nobody had run the documented bring-up on a real machine.
This release is the result of doing that — a throwaway Unix user, these templates, a stubbed runtime,
local git origins — plus an adversarial review of the fixes it produced. Nine defects, every one
reproduced live and re-proven fixed by re-running the same test.

### Security
- **`install-host-services` was a complete bypass of `provision-agent`'s protections.** It installed
  the root-owned fleet-wide `claude-topic` wrapper *and* the fleet roster with none of the
  dirty-worktree / unpushed / roster-shrink guards. On an established box (where "it's the fresh-host
  bootstrap" stops being true) that is the same root-execution channel the config model exists to
  forbid, reachable through the other door. Both guards now apply there too.
- **The fleet-wide wrapper install no longer runs first.** It was step 1, so a provisioning that
  failed at step 2 still left *every other agent's* wrapper replaced, with nothing to roll it back —
  reproduced when a failed test run swapped the live wrapper. It now runs only after this agent's own
  clones, symlinks and settings are in place; the read-only git guards that can abort it stay at
  step 0, before anything is mutated at all.

### Fixed
- **Provisioning silently redefined the whole fleet.** Refreshing the installed roster from the
  provisioner's clone replaced it wholesale: reproduced end-to-end, one run left
  `/usr/local/share/agentic/fleet-agents` containing **only** the newly-provisioned agent, so
  `kb-sync` stopped syncing and `agentic-monitor` stopped watching four live agents — silently, since
  a monitor cannot alarm about agents it no longer knows. Both installers now **refuse** a roster
  that drops names which still have a Unix user and a brain repo on the box, and the roster is only
  mutated after that guard can no longer abort. Verified it fires on that exact case and does not
  block a legitimate superset.
- **A freshly provisioned agent's topics had no stored sessionId at all** — `topics.state` did not
  even exist. `claude-topic list` showed `active` with an empty session, which the runbook itself
  calls unhealthy, and the next reboot would have started **blank conversations and orphaned the
  history** (the incident class the wrapper exists to prevent, reached through the provisioning
  door). Provisioning now captures each sessionId, with a retry budget larger than the 15s the
  wrapper itself allows for the session file to appear.
- **Nothing could detect that state afterwards.** Neither the monitor nor the divergence check ever
  looked at `topics.state`, so a scrolled-past warning was the only signal. The daily check now
  asserts that every **enabled** topic has a stored sessionId — fixture-proven to fire on a removed
  state row and to stay silent on a healthy fleet.
- **Roster comparisons now strip CR.** With CRLF line endings the new guard both false-positived
  (blocking a legitimate run) and false-negatived (waving a drop through). Fixed in every roster
  reader.
- **A brand-new brain was dirty from minute one**: the fleet-common skill symlinks provisioning
  creates were untracked, and nothing said so. Provisioning now reports them (it deliberately never
  commits into an agent's own repo) and the runbook says to commit them.
- **Every adopter's brain reported four broken references on day one.** The brain template's README
  pointed at `docs/*.md` files that exist in *this* repo, not in a deployed brain — four standing
  findings in the daily report, which is how a report teaches you to ignore it. The pointers are now
  exact and outside backticks, so they are precise without being checked as repo-relative paths.
- **The bring-up never installed `gh` or `rsync`**, which the documented procedure hard-requires: a
  literal stranger dead-ended at the token step with `gh: command not found`.

### Verified working (the point of running it)
The `gh` precondition blocks as designed; `memory-mirror` refused to push a repo that already had
unpushed work and exited non-zero; `remember` + `restart` resumed the same conversation; the
committed `shared` symlink survives `cp -r` and resolves; teardown via the REMOVE checklist left no
failed unit, no timer and no home behind.

## [0.6.1] — 2026-07-30 — What the adversarial review of v0.6.0 found

v0.6.0 shipped with "no known holes"; an independent adversarial review (a fresh agent, briefed to
refute, reading the repo as a stranger) found ten real issues the same afternoon — including one the
release itself introduced. Every claim was re-verified line-by-line before fixing; the assertions
below were fixture-proven to fire.

### Security
- **`provision-agent` sourced the fleet-wide root-owned wrapper from the first `infra` clone in ANY
  agent's home.** Introduced by v0.6.0's generalization (the reference deployment pins the path). Any
  unprivileged agent with org read could clone `infra` into its own home with malicious *committed*
  changes — the dirty-worktree guard passes on committed changes — and alphabetical first-match would
  install its `bin/claude-topic` root-owned for every agent. Now resolved from the **invoking user's**
  home (`SUDO_USER`), and a clone **ahead of origin is a hard FAIL** (unpushed commits must not reach
  a fleet-wide root install). `agentic-divergence-check` had the same first-match glob for its
  comparison source; it now derives `INFRA_DIR` from the root-written manifest instead.
- `claude-topic new` rejects newlines/CR in display names (a multi-line name wrote a second, valid
  row into the TSV registry — row injection).

### Fixed
- **`agentic-monitor` silently dropped the last registry line when it lacked a trailing newline**
  (`while read` returns 1 on an unterminated final line) — that topic was simply never monitored.
  Now read via charset-filtered awk, like every other registry consumer. Fixture-proven.
- **The dead-man's switch ran green against the placeholder URL.** The example env pre-filled
  `HC_URL=https://hc-ping.com/REPLACE-…`, the `:?` guard only catches *unset*, and ping failures are
  deliberately swallowed — skip the monitoring step and the monitor reports success forever while
  pinging nothing. The example now ships empty values (the guard fires loudly) and a still-a-
  placeholder URL is FATAL.
- **The roster reconciliation was a no-op in exactly the shipped state.** With an existing-but-empty
  roster (what the template ships), `AGENTS` fell back to the discovered set and the both-ways
  comparison compared discovery against itself. The fallback now applies only when the roster *file*
  is missing; an empty roster with brains on disk drifts per brain, and per-brain checks iterate the
  union. Fixture-proven (8 findings fire on a live fleet with an emptied roster).
- **The walkthrough never installs `gh` or `rsync`**, which the procedure hard-requires (token
  wiring, provisioning auth check, nightly mirror): a literal stranger dead-ended at step 7 with
  `gh: command not found`. Both docs now install the four runtime deps explicitly.
- **The shipped permission template allowlisted the `topic` wrapper this release deleted** (and not
  `claude-topic`, which agents actually run) — every newly-provisioned agent got dead allowlist
  entries. Fixed, along with the wrong `node` path.
- **`docs/memory.md` said the mirror "ships disabled — enable when you want it"**, contradicting
  v0.6.0's own provision-enables-it-with-disclosure behavior *and* the divergence check that asserts
  the timer on. The disclosure a cautious adopter reads first now matches what happens.
- `manage-agents.md` used paths that don't exist in a deployed org (`templates/infra/...`), taught
  hand-editing the roster that `provision-agent` now maintains, and its REMOVE checklist omitted the
  memory-mirror timer (a leftover instance fails nightly after `userdel` and pages every cycle) and
  the roster line. All three fixed.
- Stale text: `agent-ops-and-portability.md` still said the bare `topic` symlink survives; the env
  example still named the deleted weekly `agentic-update-check`; the divergence timer's comment still
  told a human to enable what the installer enables; `README_AGENT` claimed a misnamed brain makes
  `kb-sync` skip it (kb-sync is roster-driven and name-agnostic — it is the monitor, the divergence
  check and the mirror that go blind). The brain template's `.gitignore` carried a duplicate
  `hosts.yml` and a `deploy/topics.state` path that never existed.

## [0.6.0] — 2026-07-30 — The audit release: propagate everything the reference deployment learned, delete what drifted

A full adversarial audit of both sides (the reference deployment and this repo) found that a dozen
safety/correctness fixes had landed privately without their `[Unreleased]` line ever being written —
so this release ports **all** of them, replaces that convention with a mechanical release-time diff
(see CONTRIBUTING §Releases), and deletes the pieces whose absence was an improvement. Every
assertion added here was proven against a deliberately-broken fixture before shipping; a CLEAN run
was never accepted as evidence.

### Security
- **`bash -lc` eliminated from every script that runs commands as an agent** (`agentic-divergence-check`,
  `memory-mirror`, `provision-agent` — `agentic-monitor` was fixed in 0.4.1). A login shell sources the
  *audited agent's own* `~/.profile`, so one planted shell function made the drift detector report CLEAN
  because the thing it audits told it to. Now `bash --noprofile --norc -c` with an explicit `PATH` that
  deliberately excludes agent-writable dirs; the four identical `AGENT_PATH` definitions are themselves
  asserted identical by the daily check. The `fleet-brain-change` runbook's copy-paste examples taught
  the same hole for interactive cross-agent maintenance — hardened the same way.
- **Registry keys are untrusted input to root's shell.** The divergence check reads `deploy/topics.tsv`
  (agent-writable); keys are now charset-filtered and passed as positional arguments, never interpolated —
  a crafted key could otherwise suppress its own drift finding.

### Fixed
- **`memory-mirror` committed and pushed work that was not its own.** Unscoped `git add`/`diff`/`commit`
  swept an agent's staged half-finished edits into the nightly `[mirror]` commit, and an unconditional
  `git push` published every pre-existing unpushed commit, unreviewed, on the timer's clock. All git
  operations are now path-scoped to `memory/auto`, the pre-existing `ahead` count is read *before*
  committing, and the job refuses to push anything but its own work.
- **`provision-agent` could delete an agent's settings.** `rm -f settings.json && install` under
  `set -e` meant a failed install exited with the permission allowlist *gone*. Now installs to a temp
  name and `mv`s atomically. Also: the topic registry is parsed on literal TABs (a `read key name` split
  on any whitespace and silently dropped a final line with no trailing newline); installing the fleet-wide
  wrapper from a dirty or behind-origin infra clone is refused/warned instead of silent; a broken
  provisioning now exits non-zero for the memory-mirror step too.
- **`claude-topic` mutations of the versioned registry are now durable** (`reg_commit`): registering or
  removing a topic commits and pushes `deploy/topics.tsv` path-scoped — with a checked `add` for the
  brand-new-registry case and a refuse-to-push guard when the repo already has unpushed commits (pushing
  would publish unrelated work and mask the divergence the daily check reports). A failed `new` now rolls
  back all three of its half-built artifacts (registry row, enabled unit, stored sessionId) instead of
  leaving orphans no check could see.
- **`agentic-divergence-check` had fail-opens and blind spots**, all fixture-proven closed: a branch with
  no upstream read as "in sync" (both rev-list counts silently 0); a failed fetch read as clean; a missing
  roster was a stderr warning nothing reads. New assertions: `topics.tsv` tracked + matching HEAD +
  agreeing both directions with the systemd units actually enabled; per-agent installed artifacts
  (`claude-settings.json`, the topic unit, and **any** `deploy/*.service|*.timer`) match their sources —
  and, in reverse, **no enabled user unit exists that the brain does not declare** (found live: an MCP
  service existing only on the box, secret inline, that a rebuild would have silently lost); linger per
  agent; a `memory-mirror@` timer enabled per roster agent — enumerated via `list-units`, because
  `list-unit-files --state=enabled` returns nothing for template instances and the first version of that
  reverse check was dead code that could never fire.
- **`kb-sync` exited 0 on a 100% skip rate** — a dead token or GitHub outage was indistinguishable from a
  clean run. All-repos-failed now exits 1 (the monitor's 2-cycle hysteresis absorbs transients); a single
  skip stays non-fatal (an agent's WIP is normal).
- **`install-host-services` left its own jobs disabled** and printed "[ok] timers enabled" even when
  enabling failed. It now enables everything it ships (a checker that is off is worthless, and "enable it
  later" is a step that does not happen), reports per-timer failures honestly, installs the `claude-topic`
  wrapper (a fresh host previously got a manifest row pointing at a file the installer never wrote), and
  derives `installed.manifest` from the installs themselves — the hand-maintained pair list (add an
  install, forget the pair, artifact unverified forever) cannot drift anymore. Per-agent memory-mirror
  timers stay gated behind `--enable-writers`/provisioning, with disclosure: they are unattended writers.
- **`agentic-monitor` now sweeps failed per-agent *user* units** — an agent's own service (e.g. an MCP
  server) could fail forever with no alarm — and reads the fleet roster as its source of truth, alarming
  (while falling back to on-disk discovery) if the roster is missing rather than silently narrowing its
  own scope.
- **`claude-topic@.service` could park every topic in `failed` at boot.** `After=network-online.target`
  is a no-op in the user manager (the target does not exist there), so topics start before the network;
  with `StartLimitBurst=5`, five fast failures wedged the unit until a human ran `reset-failed` — on a
  box whose point is unattended recovery. The start limit is gone (a permanently-broken topic flaps
  loudly instead, which the monitor pages on), `RestartSec` is 10s, and the misleading dependency is
  removed with a comment explaining why.
- **The `shared` symlink the architecture describes was never actually committed** by the documented
  bring-up (it was created *after* the seed commit and never pushed). The brain template now ships it.
- The daily check's report line and the divergence-check/monitoring/patch-management docs described the
  superseded weekly-report arrangement; all rewritten for the folded daily model.

### Changed
- **One bootstrap layout, deliberately.** `deploy/home-CLAUDE.md` and `AGENTS.md` are **removed**; the
  brain's root `CLAUDE.md` (absolute paths, symlinked to `~/CLAUDE.md`) is the single entry point, and
  `provision-agent`/`agentic-divergence-check` accept only it. The wiring is honestly Claude-Code-only —
  Remote Control is the reason this stack exists; the brain *content* remains portable Markdown
  (`docs/portability.md` rewritten accordingly).
- **The weekly `agentic-update-check` is folded into the daily divergence check** (deleted: its script and
  units). One file checks and alarms only when there is something to act on, the drift findings ride in
  the alert body itself, and the timer runs at 08:00 — after `apt-daily-upgrade`'s window, so a security
  update about to be auto-installed is not reported as pending.
- **The fleet roster is authoritative everywhere** (`kb-sync` refuses to run without it, the monitor
  alarms on its absence, the divergence check reconciles it against disk both ways), and it is
  **maintained by `provision-agent`**, not by hand — the template ships it empty.
- `approval-policy.md`: commit **and push** are one atomic unit of work — an unpushed commit is not a
  finished task (learned when push silently became optional busywork and clones drifted).
- `agent-audit`: new step 0 — refresh `shared/` first, or a freshly-edited fleet-common skill executes
  with its previous body; findings are now gathered into one batched decision instead of five
  interruptions.
- `fleet-brain-change`: a dirty `deploy/topics.tsv` is no longer "normal runtime dirt" to keep out of
  your commit — after `reg_commit` it is the signature of a failed registry commit, and the runbook now
  says to investigate it.
- `CONTRIBUTING.md` §Releases: the release delta is **derived by diffing `templates/` against the
  reference implementation**, hunk by hunk, instead of remembered via `[Unreleased]` entries written "at
  judgement time" — this audit proved that convention does not fire.
- `docs/reference-architecture.md`: the fleet is four agents (a finance/admin agent joined 2026-07-29),
  and the secrets section now describes the *actual* state (per-user token files restored by hand;
  Vaultwarden as the recommended store is the documented open item, not the achieved state).
- `docs/monitoring.md`: documents the user-unit sweep and makes `MONITOR_EXPECT_CONTAINERS` maintenance
  an owned step of your deploy/remove procedure, in both directions.

### Removed
- `templates/infra/scripts/agentic-update-check` + its service/timer (folded, above).
- `templates/kb-agent-template/deploy/home-CLAUDE.md` and `templates/kb-agent-template/AGENTS.md`
  (single-file bootstrap, above).
- The `[Unreleased]`-at-judgement-time working convention (replaced by the release-time diff).

## [0.5.0] — 2026-07-29 — Provisioning correctness, and stop steering people into a token that grants too much

Everything here was found the hard way: provisioning a **fourth** agent into the reference deployment
surfaced one real bug in `provision-agent`, one place where this repo documented behaviour its own code
does not have, and one recipe that actively told adopters to build the misconfiguration the access model
exists to prevent. Three agents had been provisioned without noticing any of it — the bug only bites on a
user's *first* run, and the token recipe only bites once you check what the token can actually reach.

### Fixed

- **`provision-agent` raced `loginctl enable-linger`, then reported success anyway.** `enable-linger`
  returns once the flag is set; it does not wait for the per-user systemd manager and its D-Bus socket.
  On the first provisioning of a brand-new user, `/run/user/<uid>/bus` therefore did not exist when the
  topic step ran: every `systemctl --user` call died with `Failed to connect to bus`, **no topic was
  enabled**, and the step still printed `[ok]`. It surfaces only on a user's first run — precisely when
  you are provisioning — and any later re-run looks perfect, which is how it stayed hidden across three
  agents. Now: `user@<uid>.service` is started explicitly, the bus socket is polled (30 s cap), and a
  timeout fails hard with the two diagnostic commands.
- **`provision-agent` reported a dead topic as `[ok]`.** The topic loop swallowed errors with `|| true`
  and printed `[ok] topic <key> ($(is-active))`, which rendered as `[ok] topic <key> ()` — an empty
  state presented as success. It now prints the real state, marks anything not `active`/`activating` as
  `[FAIL]`, and exits non-zero with the recovery hint. Verified by reproducing the race on a throwaway
  user (old: `Failed to connect to bus` + `[ok] topic tkey ()`; new: `[ok] linger enabled (user bus
  ready)` + `[FAIL] topic tkey (enable-failed)`, exit 1), then re-checking the success path and
  idempotency against a live agent.
- **`provision-agent-github-access.md` step 5 told you to put `kb-agent-shared` in the root-agent's and
  dev-agent's tokens with Contents: Read and write** — while the access matrix in the very same layer
  gives both of them **R** on that repo. Since a fine-grained PAT applies **one permission set to every
  repository it selects**, following the recipe granted write on the shared governance layer — the one
  grant the model exists to withhold from injection-exposed agents, and the layer every agent auto-loads
  through `kb-sync`. The per-bot repo list now matches the matrix (`kb-agent-shared` appears for the
  sole direct writer only), and it no longer omits the dev-agent's own brain repo, which the matrix
  grants RW.
- **`templates/infra/fleet-agents` described behaviour this repo does not ship.** Its header claimed to
  be the single source of truth for `kb-sync`, `agentic-monitor` and `agentic-divergence-check`; only
  the divergence check reads it — the other two deliberately auto-discover from disk, which is the
  better clone-and-run default. The comment now says which script reads it, why the other two don't, and
  what to change if you want the roster to be authoritative instead.
- CHANGELOG: restored the missing `[0.4.1]` link definition.

### Added

- **An `[Unreleased]` section**, which this project's own governance says is the trigger for propagating
  framework-level change upstream — and which did not exist, so the mechanism had nowhere to write.
- **`manage-agents.md`: a "seed the brain repo" step (a2).** A brand-new brain repo is empty, and
  provisioning an empty repo produces a broken agent *quietly*: `~/CLAUDE.md` becomes a **dangling**
  symlink (the agent boots with no bootstrap at all) and **zero topics** are enabled. The runbook now
  states the four files that must exist before `provision-agent` runs, and why each matters.
- **`manage-agents.md`: an explicit ordering rule for the first interactive login.** Authorize the
  runtime *before* the first topic starts. A topic that first starts unauthenticated registers a
  sessionId that never receives a transcript, after which `claude-topic restart` correctly refuses to
  resume a conversation that does not exist; recovery is `claude-topic restart --new <key>`.
- **`manage-agents.md`: the fleet-roster step (d)**, previously missing from the CREATE flow even though
  `fleet-agents` asks to be kept current — so every new agent left a standing finding in the daily
  divergence report, which is how you train yourself to ignore that report.
- **`manage-agents.md`: sharper validation** — a topic listed `active` with an **empty sessionId** is not
  healthy, plus re-run-idempotency and a divergence-check pass.
- **`github-access-policy.md` §Token type: "a fine-grained PAT inherits nothing".** Neither the org base
  `read` permission nor the bot account's collaborator grants reach a fine-grained token; only its own
  repository selection does. The failure mode is misleading rather than loud: an empty-selection token
  still authenticates (`gh api user` returns the bot) and still lists **public** repos, so it reads as
  working. Documents the only tests that mean anything, and states plainly that for the normal case — RW
  on own brain, R on shared — **a classic PAT is the correct choice, not a compromise**, because it rides
  the account's per-repo grants and therefore matches the matrix for free.
- **`docs/portability.md`: which of the three bootstrap files actually runs.** `deploy/home-CLAUDE.md`
  (loaded always, since the topic unit sets `WorkingDirectory=%h`), the repo-root `CLAUDE.md`, and
  `AGENTS.md` are easy to mistake for duplication. Now spells out who reads each, warns that the
  repo-root adapters are dead weight *that will drift* if you never use a second runtime, and flags the
  specific trap: the root adapter's repo-relative paths do not resolve from `~`, so "consolidating" onto
  it silently breaks every reference.

### Changed

- `provision-agent-github-access.md` is no longer titled and framed around fine-grained tokens; it now
  presents the choice as a deliberate one with a security consequence, and documents the fine-grained
  recipe as the single-repo case.
- **Rotation guidance:** rotate immediately and out-of-band if a token ever appeared in a chat, ticket,
  or transcript — including a conversation with one of these agents. Once a secret is in a transcript it
  is on disk and usually off the box; replace it instead of reasoning about who saw it.
- README: added the comparison against OpenClaw and Hermes Agent (previously committed but unreleased and
  absent from this changelog — "they are runtimes; this is a blueprint").

## [0.4.1] — 2026-07-26 — Harden `claude-topic` against a writable-by-the-agent-it-manages threat model

A security/robustness release, ported verbatim (modulo the `<org>`/`github/*` placeholders) from the
reference deployment after two rounds of adversarial review — an independent agent prompted to refute
each fix, not confirm it — caught real problems in the reviewed code before they shipped. Every finding
below was reproduced by hand before being accepted; see `docs/` for the fuller incident writeups if this
project starts one.

The thing that makes `claude-topic`/`agentic-monitor` a different class of script from most of this
repo: `topics.tsv` and `topics.state` are **writable by the very agent whose sessions they control**, and
that agent is an LLM that reads untrusted web/repo/log content. A prompt injection with write access to
the agent's own home directory is a realistic threat here, not a hypothetical one.

### Fixed
- **`save_sid` could silently collapse `topics.state` to one row.** An unreadable/corrupted state file
  masked its own read failure with `|| true`, so the next write replaced the *entire* file with just the
  one row being saved — every other topic's sessionId gone, each one's next restart starting a BLANK
  conversation (the exact failure this project's incident-2026-07-17 guard exists to prevent, just
  reached a different way). `topics.tsv`'s append had the same shape of bug: appending onto a file
  missing its trailing newline corrupted the previous row instead of adding a new one. All writes are now
  lock-serialized (`flock` + a private `mktemp`, not a shared fixed tmp name — two concurrent invocations
  could otherwise steal each other's tmp file mid-write) and abort on a read failure instead of masking
  one.
- **A display name or sessionId starting with `-` was parsed by `claude` as a flag, not as its value.**
  `--remote-control`/`--resume` take an optional/positional argument; since both files are agent-writable,
  this turned a one-shot prompt injection into a persistent, unattended reconfiguration applied on every
  restart/reboot (`claude-topic run` execs unattended, under systemd, with no human watching). Both
  values are now validated before they reach a `claude` command line.
- **`AGENT_REPO` resolution picked the alphabetically-first matching directory, silently.** A planted
  directory could shadow the real agent brain repo and take over its registry/display-name. Fixed by
  pinning the glob to the Unix username (`kb-agent-*-"$(id -un)"`) and refusing outright if more than one
  candidate still exists, rather than guessing.
- **`agentic-monitor` carried an independent, unsynced copy of that same resolution — and made a hijack
  worse, not better.** A fix scoped to `claude-topic` alone meant the wrapper would refuse to run (loud)
  while the monitor kept resolving the decoy or nothing at all and reported healthy either way. The
  monitor's per-agent check now uses the identical pinned-glob logic and alarms on all four abnormal
  states (repo missing, ambiguous, resolved-but-no-registry, user-bus unreachable) instead of just one.
- **`agentic-monitor`'s per-agent check ran a login shell (`bash -lc`), which sources the agent's own
  (agent-owned) `~/.profile`/`~/.bash_profile`.** A single planted shell function
  (`systemctl() { return 0; }`) there silently neutralized every health check in that block, regardless
  of how correctly the repo resolved — reproduced on a real dotfile, confirmed byte-identical afterward.
  Switched to `bash --noprofile --norc -c` with an explicit `PATH`.
- Registry keys were never charset-validated before an unquoted `for k in $(...)`; a key of literal `*`
  would glob-expand against the process's working directory. Now filtered through the same charset as key
  validation elsewhere, with a warning for anything dropped.

### Investigated and deliberately NOT done
- **Root-owning the per-agent systemd unit file** (`~/.config/systemd/user/claude-topic@.service`),
  mirroring the root-owned wrapper binary. Proposed, then shown — and independently reproduced — to be
  bypassable via `rm`+recreate, `mv`, or even `sed -i` (which rewrites via rename, not in-place): only the
  *containing directory's* permission gates those, and the agent owns its whole home tree. Shipping it
  would have looked like a closed persistence gap without closing one. The real fix is root-owned
  **system** units (`/etc/systemd/system`) with `User=<agent>` plus a scoped polkit/sudo rule — a bigger
  architectural change, left for a deliberate future decision rather than folded in here.

## [0.4.0] — 2026-07-25 — Three more proven skills

Additive release: the shared layer now ships five fleet-common skills instead of two. Each was written
for, and repeatedly used by, the reference deployment before being generalized here — the rule this
project follows is that a skill earns publication by proving useful, not by seeming like a good idea.

### Added
- **Three more fleet-common skills**, generalized from the reference deployment after they proved
  useful there: **`advisor-review`** (how to get an independent adversarial second opinion out of a
  sub-agent, with the constraints it must always be given and the verify-before-you-act rule),
  **`decision-loop`** (sparring procedure for strategic calls: strawman, attack, converge, record), and
  **`knowledge-governance-workflow`** (OKF frontmatter and hygiene for a brain). `kb-agent-shared/skills/`
  now ships five.

## [0.3.0] — 2026-07-25 — Make the scaffold actually work

A correctness and honesty release. An independent pre-release audit walked the documented bring-up path
end-to-end and found that an adopter finished it with an agent that booted to a deleted file, had no
discoverable skills, an unfilled owner profile and an empty memory directory. Nothing new was worth
shipping on top of that, so this release fixes the scaffold, narrows the claims to what the code
actually does, and adds the one new thing that prevents the same rot returning: a structural linter.

### Added
- **`agentic-divergence-check`** — a read-only daily linter for brain drift: declared shape, adapter
  wiring, folder-skill metadata, symlink resolution, runtime skills registration, live `~/CLAUDE.md`,
  clone-vs-origin agreement, broken references in active docs, and roster-vs-reality. It checks
  **invariants, never technology vocabulary**, so it does not rot — see
  [`docs/divergence-check.md`](docs/divergence-check.md) for why that distinction matters. Drift does
  not page you; it surfaces in the weekly report.
- **`fleet-agents`** — one roster read by every host script, so adding an agent cannot leave it silently
  uncovered by some of them.
- **`skills-archive/`** — retired skills live outside `skills/`, so the runtime stops loading them while
  their reasoning stays in git.
- **`memory-mirror` (optional, timer disabled by default)** — a deterministic, secret-scanned,
  fail-closed mirror of the runtime's working memory into `memory/auto/`. No model involved. Named for
  what it does: the earlier name (`dream`) promised a reflect-and-consolidate pass that was evaluated
  and not adopted, so keeping it would have been the same kind of over-promise this release removes
  from the docs. Commits are prefixed `[mirror]`.
- `memory/README.md`, a `distilled-memory.md` stub and `episodic/` now ship in the brain template.


### Fixed
- **`templates/infra/scripts/provision-agent` now creates the `~/.claude/skills` whole-directory
  symlink.** Without it an adopter's skills were silently invisible to the runtime, contradicting the
  auto-registration promised in `docs/skills.md`.

### Removed
- **The `handoffs/` directory and the file-based handoff channel.** Cross-agent handoffs are now relayed
  by the owner in chat: the sending agent writes the brief as Markdown, the owner pastes it into the
  receiving agent's session. Rationale (documented in `docs/multi-agent-governance.md`): once the shared
  repo is write-restricted to the single privileged agent, a peer-writable handoff directory re-opens a
  cross-agent write channel for a workflow that is low-volume and benefits from the owner seeing every
  brief anyway. Fewer moving parts, one less thing to secure and sync.
- **The `dream` nightly-consolidation script, prompt and units are no longer shipped in
  `templates/infra/`.** The version published in v0.2.0 was an early draft that failed open, granted the
  model `Bash(git *)`, had no secret scan before committing, and cleaned the worktree destructively — not
  something to hand to strangers as root bash. The mechanism is now documented as experimental in
  `docs/memory.md` (reference implementation only). **If you copied it from v0.2.0, do not run it.**

## [0.2.0] — 2026-07-25 — Brain framework v2

### Added
- **Identity split** — `SOUL.md` (durable identity: who the agent is, voice, principles) +
  `OPERATING.md` (operating contract: scope, threat model, gates, bootstrap) replace the single
  `system-prompt.md`. Thin `CLAUDE.md`/`AGENTS.md` adapters load both plus `shared/owner-profile.md`.
- **`shared/owner-profile.md`** — one fleet-wide profile of the owner + org, loaded by every agent, so
  the fleet holds a single consistent understanding of who it serves.
- **Skills v2** — folder-per-skill (`skills/<name>/SKILL.md`, Anthropic Agent Skills format) with
  progressive disclosure, and **whole-directory** harness registration (zero per-skill setup).
  Fleet-common skills live once in `shared/skills/` and are symlinked into each agent.
- **`skillify`** skill — the executable authoring/lifecycle companion to the skills policy.
- **`agent-audit`** skill — an interactive, human-in-the-loop brain tune-up (skills, SOUL, OPERATING,
  memory); the only path that changes an agent's capability or identity.
- **Two-tier memory** — runtime auto-memory (non-canonical working cache) distilled into the Git brain
  (`memory/distilled-memory.md` + `episodic/` + machine-mirrored `auto/`), which is canonical.
- **Nightly "dreaming"** — `infra/scripts/dream` + per-agent `dream@` systemd timer (opt-in, disabled
  by default): a deterministic memory mirror plus a tightly-scoped model run that distils memory and
  appends suggestions to `memory/dream-log.md`. Enforced by the wrapper to touch only `memory/`, so it
  can never alter identity/skills/config. See `docs/memory.md`.
- **Docs** — `docs/skills.md`, `docs/memory.md`; `portability.md`/`architecture.md` updated for the
  identity split.

### Changed
- `policies/skills-policy.md`, `policies/memory-policy.md`, `templates/agent-template.md`,
  `templates/skill-template.md` updated to the v2 model.

### Removed
- `templates/kb-agent-template/system-prompt.md` — superseded by `SOUL.md` + `OPERATING.md`.

## [0.1.0] — 2026-07-24 — Initial framework

### Added
- First public release: per-agent brain repos (`kb-agent-<role>-<name>`) + a shared governance layer
  reached via a committed `shared/` symlink (sibling clone; no submodules); scaffolding templates;
  infra (systemd-supervised Remote Control topics, `kb-sync`, `provision-agent`, monitoring with a
  dead-man's switch); and the docs write-up.

[0.18.2]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.18.2
[0.18.1]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.18.1
[0.18.0]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.18.0
[0.17.1]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.17.1
[0.17.0]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.17.0
[0.16.3]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.16.3
[0.16.2]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.16.2
[0.16.1]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.16.1
[0.16.0]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.16.0
[0.15.3]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.15.3
[0.15.2]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.15.2
[0.15.1]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.15.1
[0.15.0]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.15.0
[0.14.0]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.14.0
[0.13.0]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.13.0
[0.12.0]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.12.0
[0.11.2]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.11.2
[0.11.1]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.11.1
[0.11.0]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.11.0
[0.10.1]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.10.1
[0.10.0]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.10.0
[0.9.0]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.9.0
[0.8.10]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.8.10
[0.8.9]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.8.9
[0.8.8]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.8.8
[0.8.7]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.8.7
[0.8.6]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.8.6
[0.8.5]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.8.5
[0.8.4]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.8.4
[0.8.3]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.8.3
[0.8.2]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.8.2
[0.8.1]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.8.1
[0.8.0]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.8.0
[0.7.2]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.7.2
[0.7.1]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.7.1
[0.7.0]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.7.0
[0.6.8]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.6.8
[0.6.7]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.6.7
[0.6.6]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.6.6
[0.6.5]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.6.5
[0.6.4]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.6.4
[0.6.3]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.6.3
[0.6.2]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.6.2
[0.6.1]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.6.1
[0.6.0]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.6.0
[0.5.0]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.5.0
[0.4.1]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.4.1
[0.4.0]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.4.0
[0.3.0]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.3.0
[0.2.0]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.2.0
[0.1.0]: https://github.com/Valiant-Codex/claude-fleet-codex/releases/tag/v0.1.0
