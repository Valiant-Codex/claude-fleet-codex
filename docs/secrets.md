<!-- title: Secrets — out of Git, in a store you can restore -->
# Secrets

The one rule that never bends: **secrets never go in Git.** Not in a brain repo, not in
`kb-agent-shared`, not in `infra` — nowhere. Everything else about an agent is versioned and portable;
secrets are the deliberate exception, and this doc is how you handle them without losing portability.

## What counts as a secret

- Each agent's **GitHub token** (its bot PAT), wired at `~/.config/gh/hosts.yml` (mode 600).
- **MCP server secrets** (API keys) — held in the runtime's own user-scoped config (see the caveat in
  [`context-budget.md`](context-budget.md): a `.mcp.json` in the brain repo is **not** read when the
  session's cwd is the agent's home). If you wire MCP config explicitly with `--mcp-config`, use
  `${ENV}` placeholders there, with the real
  values in `~/.claude.json` (mode 600) and/or a `~/.config/<agent>/secrets.env` that you wire yourself (the
  shipped topic unit reads no such file: add `EnvironmentFile=` to it in `infra` if you want one).
- The monitoring **`HC_URL`** (a capability URL) in `/etc/agentic-monitor.env` (mode 600).
- Any provider tokens (VPS API, Cloudflare, deploy tokens, etc.).

If any secret passes through an agent's session and gets persisted anywhere in Git, treat it as exposed
and **rotate it**.

## How they're referenced (so the structure stays in Git, the value doesn't)

`.mcp.json` and unit files carry **placeholders**, never values:

```jsonc
// .mcp.json — structure is versioned, secrets are ${ENV}
{ "mcpServers": { "example": { "command": "npx", "args": ["-y", "some-mcp"],
  "env": { "SOME_API_KEY": "${SOME_API_KEY}" } } } }
```

The real `SOME_API_KEY` lives only on the box. This is what lets the config be public/portable while the
secret stays private.

## Where to keep the copy you restore from: off the box

For a fresh-box restore you need the secrets somewhere **restorable without pasting each one by hand**, and
that somewhere must survive the loss of the box. Two parts:

- **An encrypted backup that leaves the VPS every night** and includes the files that hold secrets
  (`~/.claude.json`, `~/.config/gh/hosts.yml`, any `secrets.env`, the build user's credentials,
  `/etc/agentic-monitor.env`). A tool such as [restic](https://restic.net) to an object store does it. When you
  introduce a new secret, check its file is under a path the backup covers.
- **The backup's password and the storage login in the owner's own password manager**, hosted elsewhere or on
  the owner's devices. Without them the backup is unreadable, and nothing on the box can replace them.

> ⚠️ **Do not run the secret manager on the box it is meant to rebuild.** Until v0.15.3 this guide recommended a
> self-hosted Vaultwarden as one more app on the VPS. The reference deployment ran it for five months and
> removed it. The reasons: it is lost with the box, which is the one moment you need it, and root on the box
> (so your privileged agent, and whoever gets into its session) can read it. If you want a self-hosted secret
> manager, give it a different machine.

**Test a restore** now and then: an untested backup is a guess, not a safety net.

## The restore flow (what "portable secrets" actually means)

```
new/replacement VPS
   ├─ 1. get the backup's password and storage login         ← the only pre-box step
   ├─ 2. create Unix user(s); install Claude Code (+ Node)
   ├─ 3. restore each agent's gh token + MCP secrets from the backup (out-of-band)
   ├─ 4. clone infra, run install-host-services once
   └─ 5. ORG=<ORG> provision-agent <user> <brain>                       ← everything else from Git
```

## Guardrails

- The `.gitignore` of each template already excludes `*.env`, `*.key`, `*.crt`, `hosts.yml`,
  `.claude.json`, and `settings.local.json`. Don't remove those lines.
- The privileged agent can update any secret on the owner's behalf from chat — the owner doesn't need
  shell access — but **creating, storing, or rotating a secret is a human-confirm gate** (see
  [`../templates/kb-agent-shared/policies/approval-policy.md`](../templates/kb-agent-shared/policies/approval-policy.md)).
- Never commit a real capability URL (healthchecks ping URLs included) — they're secrets too.
