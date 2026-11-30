---
tag: opencode-agents
author: jay-flowers
category: gotcha
created_at: 2026-11-30T12:57:02Z
identity: opencode-agents-20261130T125702-jay-flowers
tier: draft
as_of: "containerfile@ed1557f0af926ac95d1821795a41c193b381aa38"
evidence:
  - "unbound-force/containerfile#26"
  - "containerfile:.opencode/agents/divisor-adversary.md"
  - "containerfile:.opencode/agents/cobalt-crush-dev.md"
  - "learning/review-dispatch-20261125T223725-jay-flowers"
---

In the unbound-force/containerfile repo, twelve .opencode/agents/ files (cobalt-crush-dev, constitution-check, mx-f-coach, and the nine divisor personas adversary/architect/curator/envoy/guard/herald/scribe/sre/testing) carried a stale frontmatter pin `model: google-vertex-anthropic/claude-opus-4-6@default` inherited from a 2026-04-11 scaffold. On any machine without that provider, spawning those agents fails hard with "Model not found", which broke review-council dispatches (see website#482 losing two personas the same way). The fix (issue #26, branch quick/remove-agent-model-pins, 2026-11-30) deleted exactly that one line from each file so agents inherit the session model like the other nine agent files. Root-cause lesson: `uf init` stopped writing model pins on 2026-04-24 (unbound-force@ba55b8eb) and treats agent files as user-owned, never updating them — so stale frontmatter pins survive toolkit re-scaffolds indefinitely and must be audited manually with `git grep -n '^model:' .opencode/agents/`. Model selection belongs to OpenCode's config hierarchy (subagent inherits invoking primary, then opencode.json, then user override), per unbound-force design decision D11.
