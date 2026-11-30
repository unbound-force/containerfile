---
tag: agent-config
author: jay-flowers
category: gotcha
created_at: 2026-11-30T13:26:58Z
identity: agent-config-20261130T132658-jay-flowers
tier: draft
as_of: "unbound-force/containerfile@5cf3739be239a2edf517aa3618ea5cb74579378b"
evidence:
  - "unbound-force/containerfile#26"
  - "unbound-force/containerfile#27"
  - ".opencode/agents/divisor-adversary.md"
---

Agent frontmatter `model:` pins (e.g., google-vertex-anthropic/claude-opus-4-6@default) make subagents undispatchable with "Model not found" on any machine lacking the pinned provider. Org-wide convention (unbound-force unified-config "Agent Model Cleanup", website #485, containerfile PR #27): agent files carry no `model:` field and inherit the session model; the uf scaffold no longer injects one, but repos scaffolded before 2026-04-24 may carry lingering pins — audit with `git grep -n '^model:' -- .opencode/agents/`. Harness-enforced `tools.*` frontmatter, not the model pin, carries each agent's security posture.
