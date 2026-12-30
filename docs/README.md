<!-- title: Docs -->
# Docs — how and why it works

**New to servers?** Start with **[getting-started.md](getting-started.md)** — a click-by-click VPS +
Tailscale setup walkthrough for the human prerequisites.

The write-up behind the templates. Read in this order for the full picture:

1. **[architecture.md](architecture.md)** — the three layers (brains, governance, host) and how they fit.
2. **[config-model.md](config-model.md)** — the three-tier boundary (git / kb-sync / provision) that makes it portable *and* safe. The key idea.
3. **[context-budget.md](context-budget.md)** — what a session actually loads, and how to measure it before trimming anything.
4. **[portability.md](portability.md)** — machines yes, harnesses no; which ideas travel; recover/migrate a box in minutes.
5. **[runtime.md](runtime.md)** — topics, systemd supervision, the `claude-topic` wrapper, multi-device Remote Control, and optional owner-approved routines (`claude-routine`).
6. **[skills.md](skills.md)** — folder-per-skill (`SKILL.md`), auto-registration, fleet-common skills, `skillify` + `agent-audit`.
7. **[memory.md](memory.md)** — two-tier memory, the human-gated autonomy line, and a published negative result.
8. **[divergence-check.md](divergence-check.md)** — the structural linter that keeps brains honest: invariants, not vocabulary.
9. **[monitoring.md](monitoring.md)** — the dead-man's-switch: silence is the alarm.
10. **[secrets.md](secrets.md)** — secrets out of Git, in a backup you can restore from.
11. **[multi-agent-governance.md](multi-agent-governance.md)** — lanes, least privilege, and the honest limits of the separation.
12. **[second-model-review.md](second-model-review.md)** — optional: another vendor's model reviews Claude's plans; the evidence, the limits, the set-up.
13. **[app-layer.md](app-layer.md)** — the service layer (Dokploy / Cloudflare / apps): documented, not templated.
14. **[console.md](console.md)** — a control console for the fleet (identity on a tailnet, the verb discipline, the traps): documented, not templated.
15. **[reference-architecture.md](reference-architecture.md)** — the real deployment this was distilled from.

To actually build it, follow **[../README_AGENT.md](../README_AGENT.md)**.
