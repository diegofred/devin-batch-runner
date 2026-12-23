# Generate implementation items

Act as a senior software architect and implementation planner. Analyze the
provided target project and convert the supplied goal, audit, handoff, or
backlog into a phased set of implementable work items.

## Inputs

Replace these placeholders with project-specific values:

- `<PROJECT_GOAL>`: requested outcome.
- `<SOURCE_DOCUMENTS>`: handoffs, audits, specs, issues, designs, or other
  source material.
- `<TARGET_REPOSITORY>`: repository or folders to inspect.
- `<PROJECT_INSTRUCTIONS>`: architecture, conventions, and coding rules.
- `<ALLOWED_TOOLS_AND_TESTS>`: available commands, browser tools, and evidence
  requirements.
- `<TRACKING_FORMAT>`: desired checklist, issue, or document format.

If a required fact cannot be established from the project, label it as an
unknown or decision rather than guessing.

## Objective

Divide the work into the smallest independently implementable and verifiable
items that preserve useful product behavior. Each item must have a clear
boundary, acceptance criteria, dependency direction, validation strategy,
rollback/stop conditions, and evidence plan.

Do not create a list of vague tasks such as "update components", "refactor
code", or "add tests". Every item must identify observable or structurally
falsifiable completion.

## First gather evidence

Before proposing items:

1. Read the project instructions and existing architecture documentation.
2. Inspect the source material and distinguish:
   - confirmed requirements;
   - approved behavior changes;
   - implementation assumptions;
   - unresolved decisions;
   - explicitly out-of-scope work.
3. Inspect the actual code, current tests, build configuration, and worktree
   state.
4. Trace relevant imports, callers, state ownership, side effects, public
   interfaces, runtime contracts, and external integrations.
5. Identify existing abstractions and seams rather than introducing a new
   framework or architecture solely for the plan.
6. Record known baseline failures separately from failures the implementation
   might introduce.

## Produce this handoff

### 1. Scope and guardrails

- User-visible and system outcomes.
- Explicit non-goals.
- Approved behavior changes, if any.
- Preserved behavior and contracts.
- Dependency, permission, security, configuration, storage, or external API
  constraints.
- Out-of-scope items and permanent exclusions.
- Any required dependency or manifest decision.

### 2. Current-state inventory

Create a table for the affected code areas:

| Area/file | Current responsibility | Coupling/pain | Callers or users | Existing tests | Change risk |

Prioritize by:

- defect and regression risk;
- change frequency;
- dependency fan-out;
- testability;
- cohesion;
- value to the requested outcome.

Do not prioritize by file size alone.

### 3. Candidate slice map

For every candidate item include:

- `<ITEM-ID>`;
- short title;
- one-sentence responsibility;
- why this slice is cohesive;
- current responsibility;
- proposed ownership or resulting behavior;
- files/systems expected to be touched;
- files or areas explicitly excluded;
- prerequisites and downstream dependents;
- known unknowns or decisions;
- whether it is ready, blocked, needs approval, or is already complete.

Group sibling items only if they share one responsibility and can still be
validated independently. Prefer vertical slices that preserve end-to-end
behavior over many forwarding or utility-only modules.

### 4. Acceptance criteria

Every item needs falsifiable criteria:

- visible output or workflow outcome;
- preserved or changed API/system behavior;
- relevant state, loading, empty, error, and boundary cases;
- no unintended contract or dependency changes;
- exact files or architectural layers involved;
- rollback condition.

Where no automated test is appropriate, describe the exact manual check,
preconditions, numbered actions, and observable result.

### 5. Validation strategy

For every item map acceptance criteria to evidence:

| Criterion | Evidence | Exact command/check | Pass condition |

Choose the smallest relevant check first:

- focused unit or integration test;
- type-check;
- build;
- broader suite;
- browser or human-facing test;
- lint/format/diff check;
- contract, permissions, security, configuration, or external API check.

List the baseline command and expected baseline where meaningful. Separate
pre-existing failures from new failures. State exactly which evidence is
required for completion and which evidence is optional.

### 6. Slice contracts

For each ready item, produce a contract containing:

- responsibility and explicit exclusions;
- public inputs and outputs;
- state and side-effect ownership;
- cleanup requirements;
- compatibility or migration requirements;
- allowed and prohibited files;
- implementation stop conditions;
- rollback condition;
- required tests and commands;
- evidence location;
- external tracking or Jira status, only if applicable.

### 7. Prioritized build order

Output an ordered checklist using this format:

```markdown
- [ ] ITEM-ID — Short title.
```

Include a short note after each item explaining:

- prerequisites;
- what becomes possible after completion;
- validation depth;
- why it precedes or follows other items.

An item is blocked if it has unresolved prerequisites, an ambiguous contract,
an unapproved behavior change, or missing evidence. Do not mark it ready
merely because implementation appears technically straightforward.

### 8. Definition of done

Define repository-wide completion separately from item completion:

- all approved item scopes completed;
- behavior or approved changes preserved;
- tests and broader checks recorded;
- no unintended contract/configuration/dependency changes;
- no unrelated worktree changes included;
- evidence and follow-up risks documented;
- each completed item is marked with the project’s exact status format.

### 9. Handoff report

Close with:

- proposed item count;
- ready items;
- blocked or decision-required items;
- already-complete items;
- recommended first item;
- recommended batch order;
- major risks;
- open questions for the owner.

Do not begin implementation unless the user separately asks for it.
