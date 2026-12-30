---
type: directory-readme
title: Shared (Fleet-Common) Skills
description: Skills used by every agent, kept once here and symlinked into each agent's skills/ so there is a single canonical copy.
tags:
- skills
- shared
- fleet
status: active
timestamp: 2026-08-11T00:00:00Z
---
# Shared (Fleet-Common) Skills

Skills that every agent uses. All nine earned their place in the reference deployment before being
published here — none is speculative. Each lives here once (canonical) and is symlinked into each agent's repo
(`ln -s ../shared/skills/<name> skills/<name>`), so it is harness-discoverable via each agent's whole-dir
`~/.claude/skills` symlink without duplication. Propagated to all clones by kb-sync.

| Skill | Purpose |
|---|---|
| `skillify/` | Author, update, or retire an agent skill in the v2 format (folder + SKILL.md, progressive disclosure, lifecycle). The executable companion to `policies/skills-policy.md`. |
| `agent-audit/` | Interactive, human-in-the-loop tune-up of one agent's brain with <OWNER> (skills, its `CLAUDE.md` contract, memory). The periodic pass where accumulated experience becomes durable change; enforces that no scheduled job alters skills or identity. Its memory pass is in `references/memory-review.md`. |
| `advisor-review/` | Get an independent, adversarial second opinion before acting: how to scope a sub-agent so it challenges rather than agrees, the constraints it must always be given, and the rule that you re-verify its load-bearing claims yourself. |
| `decision-loop/` | Sparring procedure for strategic or tactical calls — strawman, attack, converge, record — with dependency-ordered blocks and early falsification of load-bearing assumptions. |
| `knowledge-governance-workflow/` | OKF frontmatter and hygiene rules for any brain: required fields, a pre-commit checklist, and post-write verification. |
| `topic-management/` | Manage your **own** Remote Control topic sessions with the root-owned `claude-topic` wrapper — list, create, restart, rename, remove, archive, and recover an unreachable one. Self-only by construction; cross-agent work goes to the privileged agent's `manage-agents`. |
| `agent-routine/` | Create, change or remove your **own** local routine — a scheduled headless run under your Unix user, from `routines/<name>.md` in your brain repo, that runs only in the version the owner approved. **Requires the root-owned `claude-routine` CLI from `templates/infra`**; skip it in a fleet without that CLI. Runs refuse while the agent's `~/.claude/settings.json` has a non-empty `permissions.allow`, and the template's `deploy/claude-settings.json` ships one. |
| `work-tracking/` | Keep the plan and state of larger or suspended work (more than 5 things to deliver, or 2 or more left open overnight or done while the owner is away) in one work file in your own brain repo (`work/`), have a fresh agent check the plan before the owner approves it and every row against the pushed state before you say "done". The two verifier prompts are in `references/verifier-prompts.md`. Only the owner drops or narrows a row. |
| `codex-review/` | Have OpenAI's Codex review a plan, or discuss a decision, over several rounds that the owner follows in the Codex app. **Requires the `codex-review` command from `templates/infra`**, a Unix user `codex` and a ChatGPT account; skip it in a fleet without them. |

See `policies/skills-policy.md` for the authoring rules and lifecycle.

## Maintenance Rule

Update this README whenever fleet-common skills are added, removed, renamed, archived, or superseded.
