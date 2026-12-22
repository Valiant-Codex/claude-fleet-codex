---
type: directory-readme
title: Shared Governance Layer Index
description: Top-level navigation map for the <ORG> shared governance layer.
tags:
- index
- shared
- okf
status: active
timestamp: 2026-08-11T00:00:00Z
---
# Shared Governance Layer Index

Start with [`bootstrap.md`](bootstrap.md). Use this file only when you need to navigate the shared layer.

## Start Here

- [`bootstrap.md`](bootstrap.md) — minimal shared startup context and current ecosystem state.
- [`fleet-conduct.md`](fleet-conduct.md) — always-on conduct rules, imported by every agent's `CLAUDE.md`.
- [`README.md`](README.md) — purpose, operating model, and repository shape.

## Areas

- [`policies/`](policies/) — global policies that apply to every agent.
- [`skills/`](skills/) — fleet-common skills, symlinked into every agent's `skills/`.
- [`decisions/`](decisions/) — cross-agent / ecosystem decision records, including superseded history.
- *(No `handoffs/` here, by design: everything in this repo reaches every agent through the sync. Cross-agent handoffs are relayed by <OWNER> in chat or kept in a ledger repo no agent auto-loads — the Claude Fleet Codex docs, `multi-agent-governance.md`.)*
- [`templates/`](templates/) — reusable OKF templates for new documents.
- [`archive/`](archive/) — historical material that should not be loaded by default.

## Note

This repository is reached through a committed `shared/` symlink (to a sibling clone) in each agent's own repository
(`kb-agent-<role>-<name>`). Agent-specific identity, memory, skills, and tools live in that agent's
repo, not here.
