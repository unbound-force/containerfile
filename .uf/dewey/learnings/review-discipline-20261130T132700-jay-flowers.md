---
tag: review-discipline
author: jay-flowers
category: decision
created_at: 2026-11-30T13:27:00Z
identity: review-discipline-20261130T132700-jay-flowers
tier: draft
as_of: "unbound-force/containerfile@5cf3739be239a2edf517aa3618ea5cb74579378b"
evidence:
  - "unbound-force/containerfile#27"
  - "AGENTS.md"
---

When evaluating a removal as gate tampering, first verify the gate functions at all — a model pin that hard-fails dispatch gates nothing (it produces zero dispatches, not higher-quality dispatches), so removing it cannot weaken a control. AGENTS.md Gatekeeping Value Protection's protected list is enumerative (temperature, tools.write/edit/bash); values outside the list that are empirically broken are defects, not gates.
