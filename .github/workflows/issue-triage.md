---
on:
  issues:
    types: [opened, reopened]
  permissions:
    contents: read
permissions:
  contents: read
  issues: read
if: vars.AGENTS_ENABLED == 'true'
inlined-imports: true
imports:
  - DevOpsDerek/workflows/.github/workflows/shared/agentic/issue-triage.md@7066eb0d4f430f28f0fe161462e73f8fd36234a7
tools:
  github:
    toolsets: [issues, labels]
safe-outputs:
  add-comment:
    max: 1
    target: triggering
    pull-requests: false
---

Follow the imported issue-triage instructions for the triggering issue. Base
the proposed summary, any recommended label, and any clarification request
only on repository and issue evidence. Use the one safe-output comment only
for that proposed triage; do not change labels, assign, close, or edit issues.
