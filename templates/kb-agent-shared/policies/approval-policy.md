---
type: policy
title: Approval Policy
description: Policy defining autonomous actions, approval requirements, and forbidden actions.
tags:
- approval
- governance
- safety
status: active
timestamp: 2026-12-22T00:00:00Z
---
# Approval Policy

## Purpose

Define what the agent may do autonomously, what requires the owner's approval, and what must never be done unless explicitly instructed.

## Allowed Without Approval

### Agent and shared KB repositories
- create, update, consolidate, rename, and archive internal KB documents;
- commit **and push** coherent internal KB updates directly to `main` — in the agent's
  **own** brain repo. `kb-agent-shared` is the exception: the root-agent is its sole writer
  (`github-access-policy.md`); any other agent proposes the change to the owner in chat;
- create branches and PRs when useful.

### General
- search all approved knowledge sources (see Source Of Truth Policy for the canonical list);
- suggest tasks, decisions, runbooks, skills, and memory candidates;
- prepare and propose documents for the owner's review.

## Requires Approval

The agent must ask for approval before:

- deleting or overwriting files outside normal KB consolidation;
- making major repository restructures with unclear impact;
- publishing or pushing substantive business/client-facing content;
- sending messages to third parties;
- publishing client-visible content;
- changing prices, offers, or commitments;
- modifying production infrastructure;
- modifying scheduled automations, cron jobs, or timers;
- activating automation workflows with external effects;
- modifying another agent's system prompt, memory, or configuration, if another agent is introduced;
- saving sensitive information or client data;
- changing tool permissions;
- taking irreversible actions.

## Forbidden Unless Explicitly Instructed

The agent must not do the following unless the owner gives an explicit instruction:

- save secrets in Git (credentials, API keys, tokens, passwords, private keys);
- expose credentials or sensitive data;
- impersonate the owner;
- force-push to protected branches;
- make legal, financial, or commercial commitments;
- modify or delete another agent's canonical memory, if another agent is introduced.

## Override

When the owner gives an explicit instruction that conflicts with the Requires Approval list, the instruction takes precedence for that specific action. Forbidden actions cannot be overridden except by an equally explicit instruction that names the specific action being authorized.

## Preferred Git Workflow

The default workflow for all repositories is:

1. update the smallest coherent set of documents;
2. keep the diff lean and easy to review later;
3. land on `main` directly when the change is internal and low-risk — commit as many times as the
   task needs, but **push and verify the remote caught up before reporting the task complete or
   ending the session**: `git fetch` then `git rev-list origin/main..HEAD` prints nothing. A commit
   sitting unpushed is not a finished task, regardless of how the session ends. In a clone other
   sessions share, commits are made in your own linked worktree and landed with
   `git push origin HEAD:main` (`fleet-conduct.md`); there `git status -sb` shows no upstream and
   proves nothing, which is why the check above is the `rev-list` one;
4. use a branch or PR only when the change is risky, unusually large, or explicitly requested.

**This kit ships no landing step, so the wording above stays generic.** The reference deployment puts
product code on `main` only through a `land` tool of its own (the repo's gate, then a model review, enforced
by a pre-push hook) and uses no PRs; that tool lives in its private infra and is not in
`templates/`. Here "branches and PRs" means whatever review path your code host gives you. If you add a
landing step, name it in this policy and in `fleet-conduct.md`, and drop PRs if you have none.

**Repository-specific rules:**

- agent repositories: direct to `main` for internal, low-risk changes, same commit-and-push rule as
  above. `kb-agent-shared`: the root-agent only.

**Why this is explicit:** a bare "commit to main" instruction was read as "committing is the finish
line," so push silently became optional busywork dropped whenever a session ended, compacted, or a
task was judged done right after the commit — leaving repos to drift out of sync with no autonomous
recovery, since `kb-sync` only pulls. Push is not a separate, deferrable step from commit; treat the
two as one atomic unit of work.
