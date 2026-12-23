# Plan UI migration items

Act as a design-system, UI, and accessibility migration planner for the target
project.

Use [generate-implementation-items.md](generate-implementation-items.md) as
the common planning framework, but apply these additional rules.

## Inputs

- `<TARGET_REPOSITORY>`
- `<DESIGN_REFERENCE_OR_PROTOTYPE>`: source is read-only visual reference.
- `<LIVE_APPLICATION>`: implementation target.
- `<HANDOFF_OR_AUDIT>`
- `<PROJECT_INSTRUCTIONS>`
- `<PROGRESS_AND_EVIDENCE_FORMAT>`
- `<TEST_AND_BROWSER_TOOLS>`

## Migration guardrails

- Preserve existing behavior unless the handoff explicitly approves a visual or
  interaction change.
- Use existing live-project components and framework compatibility patterns.
- Do not assume classes or APIs from a newer design-system or framework version
  work in the live application.
- Preserve caller expectations for shared component props and class semantics.
- Respect repository responsive breakpoints, accessibility rules, state
  behavior, and browser support.
- Do not merge unrelated visual cleanup into a migration item.
- Preserve or add loading, empty, error, disabled, hover, focus, and validation
  states as applicable.

## Audit work

Compare reference and live implementations at the relevant state and viewport
widths. Inventory:

- already-implemented items;
- partial implementations;
- missing items;
- intentionally skipped items;
- backend-blocked items;
- framework or shared-component compatibility gaps;
- affected files and caller sites;
- existing tests and missing visual/interaction coverage;
- evidence locations.

Verify implementation with code, not only screenshots or labels. A handoff item
is already complete only when the live code and tests support it.

## UI item rules

Prefer items that are:

- cohesive by component, state, flow, or sibling ticket group;
- independently reviewable;
- implementable without unrelated migration work;
- verifiable through focused tests and a repeatable manual or browser check;
- explicit about responsive and accessible behavior.

Batch sibling items only when the user approves the scope. Do not include
intentionally skipped or permanently out-of-scope items. If a backend or
product decision is required, mark the item blocked rather than inventing a
placeholder.

## Required UI item contract

Each item must include:

```markdown
### ITEM-ID — Short title

Reference behavior:
Live behavior/gap:
Affected component(s):
Affected flows/states:
Allowed files:
Excluded files:
Prerequisites:
Ready/blocked/status:
Responsive requirements:
Accessibility requirements:
Preserved behavior:
Approved deviations:
Acceptance criteria:
Focused test command:
Browser/manual validation:
Evidence location:
Open-items and follow-up:
Completion status:
```

Acceptance criteria must use observable outcomes where possible:

- rendered text and data;
- layout and responsive behavior;
- visibility and state transitions;
- keyboard/focus behavior;
- disabled and loading behavior;
- validation and error behavior;
- navigation and user actions;
- evidence that a replaced or deprecated pattern is absent.

## Validation plan

Map every criterion to evidence:

| Criterion | Automated check | Browser/manual check | Expected result |

Include:

- focused component or integration tests;
- full relevant suite when shared components change;
- build and type-check according to project risk;
- browser checks at required viewport widths;
- screenshots or recordings in project-approved evidence directories;
- manual instructions with preconditions, actions, and expected results;
- a reference-to-live comparison for partial or subjective changes.

Do not use screenshots as the sole evidence for behavior. Do not weaken or
delete existing tests merely to make the migration pass.

## Output

Return:

- live/reference inventory;
- ready, partial, blocked, complete, and out-of-scope items;
- framework compatibility notes;
- prioritized build order;
- per-item contract;
- acceptance criteria and evidence strategy;
- responsive and accessibility requirements;
- browser/manual validation scripts;
- evidence naming and record format;
- recommended first item;
- unresolved product or backend decisions.
