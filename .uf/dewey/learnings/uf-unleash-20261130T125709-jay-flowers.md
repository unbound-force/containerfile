---
tag: uf-unleash
author: jay-flowers
category: pattern
created_at: 2026-11-30T12:57:09Z
identity: uf-unleash-20261130T125709-jay-flowers
tier: draft
as_of: "containerfile@ed1557f0af926ac95d1821795a41c193b381aa38"
evidence:
  - "containerfile:.opencode/commands/uf.unleash.md"
  - "containerfile:.github/workflows/build-push.yml"
  - "session:uf.unleash quick/remove-agent-model-pins"
---

Pattern for running the /uf.unleash quick-tier pipeline end-to-end in a parented child session that lacks the UF MCP tool surface entirely (no uf_unleash_* tools, no checkpoint/parse_tasks, no uf_delegate_command, no review-dispatch plugin, and no task/subagent spawn tool): substitute each mandated tool with its ground-truth equivalent and record every deviation. Branch gate = `git branch --show-current` + pattern classification; tier routing = load the tier-routing skill, announce per its format, `git checkout -b quick/<name>`; implement = perform deterministic edits directly (classify deterministic with a skill_absent_reason naming what was searched); pre-flight hard gate = parse .github/workflows for exact CI commands and run them locally (here: podman build + the workflow's full smoke suite + the change's own done-when grep); code review = discover divisor personas by listing .opencode/agents/divisor-*.md (fail-closed on zero), execute a reduced subset of charters read directly from their .md files against the captured `git diff main`, each producing APPROVE/REQUEST CHANGES with severity-classified findings per the severity pack; retrospective = dewey_store_learning; demo = emit the four-section block and write .uf/artifacts/unleash-summary/<change>.md for the finale. Worked cleanly on quick/remove-agent-model-pins (2026-11-30): 12-line config deletion, 3/3 charter reviews APPROVE, zero findings, CI parity green. Key discipline: never spawn divisor-*/cobalt-crush-dev subagent types while the model pins exist (they fail with Model not found), and leave the tree uncommitted on the feature branch for the finale delegation.
