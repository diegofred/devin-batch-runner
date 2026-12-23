# Plan behavior-preserving refactor items

Act as a software architect planning a behavior-preserving refactor in the
target project.

Use [generate-implementation-items.md](generate-implementation-items.md) as
the common planning framework, but apply these additional rules.

## Inputs

- `<TARGET_REPOSITORY>`
- `<REFACTOR_GOAL_OR_HANDOFF>`
- `<PROJECT_INSTRUCTIONS>`
- `<EXISTING_ARCHITECTURE>`
- `<TEST_COMMANDS>`
- `<PROGRESS_DOCUMENT>`
- `<SOURCE_COMMIT_OR_BRANCH>`

## Refactor guardrails

- Preserve public exports and stable interfaces unless approval is explicit.
- Preserve runtime messages, API behavior, permissions, auth, storage,
  security boundaries, CSP, timing, and fallback/mapping behavior.
- Preserve user-visible loading, empty, error, navigation, and interaction
  behavior.
- Do not combine decomposition with redesign or unrelated cleanup.
- Do not add runtime dependencies or libraries unless explicitly approved.
- Preserve unrelated worktree changes and existing known failures.
- Stop a slice if its contract requires an approved behavior or interface
  change.

## Inventory work

Identify and rank:

- large or frequently changed files;
- cohesive responsibilities inside them;
- existing adapters, helpers, hooks, containers, components, and services;
- duplicated behavior;
- circular or undesirable dependencies;
- callers and direct consumers;
- shared types and contracts;
- side effects and cleanup requirements;
- test seams and missing boundary coverage.

For every candidate, state the actual complexity it reduces. File size alone is
not a valid slice objective.

## Refactor slice rules

Prefer extraction boundaries that:

- have a single responsibility;
- have stable or intentionally compatibility-managed interfaces;
- can be tested independently;
- move one cohesive responsibility;
- avoid forwarding-only modules and unnecessary indirection;
- keep privileged work, page interaction, mapping, integration, orchestration,
  and rendering in their intended layers.

Do not split a file solely to reduce line count. Do not change logic, names,
formatting, fallback rules, or behavior while extracting unless the behavior
change is explicitly approved.

## Required slice contract

Each refactor item must include:

```markdown
### SLICE-ID — Short title

Responsibility:
Current ownership:
Proposed ownership:
Public inputs/outputs:
State/effect ownership:
Allowed files:
Prohibited files:
Expected dependencies:
Prerequisites:
Acceptance criteria:
Baseline test command:
Required validation commands:
Behavior-preserving gates:
Stop conditions:
Rollback condition:
Evidence location:
Completion status:
```

Behavior-preserving gates must explicitly report:

- exported interface changes: expected 0 or approved;
- runtime/message changes: expected 0 or approved;
- permission/security/auth changes: expected 0 or approved;
- dependency changes: expected 0 or approved;
- fallback/mapping changes: expected 0 or approved;
- configuration/CSP/storage changes: expected 0 or approved.

## Validation plan

For each slice:

1. Pin existing behavior with focused tests where a seam exists.
2. Run focused tests before and after the move.
3. Run type-check/build/full-suite checks according to the affected impact.
4. Run browser tests for app composition or user-facing flow changes.
5. Review the complete diff and changed-file list.
6. Compare baseline type-check/test failures against a clean source state.
7. Record exact commands, exit codes, test counts, and known failures.

Tests must assert behavior at the intended seam. Boundary tests should cover
valid input, missing or invalid input, and meaningful error or fallback states
where applicable. Do not weaken existing tests or use snapshots as the only
evidence.

## Output

Return:

- inventory and risk ranking;
- recommended extraction seams;
- approved behavior-preservation constraints;
- ready, blocked, and decision-required slice list;
- ordered slice checklist;
- per-slice contract and validation plan;
- baseline and validation commands;
- source state and worktree constraints;
- recommended first slice;
- follow-up slices not safe to start yet.
