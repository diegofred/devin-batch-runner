# Implementation-item planning prompts

These prompts ask an AI to turn a goal, audit, handoff, or design into small,
independently implementable work items.

Use [generate-implementation-items.md](generate-implementation-items.md) for
any project or work type. It produces a handoff, inventory, prioritized slices,
acceptance criteria, validation plan, and batch roadmap.

Use the specialized variants when the plan must emphasize a particular kind of
work:

- [plan-refactor-items.md](plan-refactor-items.md) for behavior-preserving
  extraction, decomposition, and complexity reduction.
- [plan-ui-migration-items.md](plan-ui-migration-items.md) for design-system,
  UI, and visual parity migrations.

The prompts are designed to be copied into a planning agent or issue-preparation
session. They should not assume a framework, repository layout, ticket system,
test runner, or commit policy.

The recommended workflow is:

1. Provide the goal or source handoff.
2. Run the relevant planning prompt.
3. Review the proposed items with repository and product owners.
4. Approve or revise the scope, dependencies, and validation strategy.
5. Add the items to the target project's checklist or tracking document.
6. Execute the approved items through a one-item-per-run pipeline.
