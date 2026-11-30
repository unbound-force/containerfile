---
tag: agent-config
author: jay-flowers
category: gotcha
created_at: 2026-11-30T13:27:01Z
identity: agent-config-20261130T132701-jay-flowers
tier: draft
as_of: "unbound-force/containerfile@5cf3739be239a2edf517aa3618ea5cb74579378b"
evidence:
  - "unbound-force/containerfile#27"
---

Removing an agent's `model:` frontmatter pin only takes effect after an opencode session restart — the agent registry resolves and caches pinned models at session start, so in-flight sessions keep failing dispatch against the removed pin.
