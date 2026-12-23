---
name: handoff-slice-pipeline
description: Run a project-agnostic, one-item-per-run handoff pipeline — select work, implement, validate, record evidence, and hand off for manual review
argument-hint: "[ITEM-ID(s)] or 'next'"
triggers:
  - user
  - model
---

Orchestrates a run of a tracked implementation handoff end to end. Work through the configured build order or backlog until the selected item can no longer be continued. Implement at most one item per run unless the user explicitly requests a batch.

Use repository- and workflow-specific values only when they are discovered in the active project's instructions and configuration files. Do not assume a framework, ticket system, test runner, evidence format, or commit policy.

## 1. Establish the run contract

- Read the repository instructions, the handoff source, the progress checklist, and the project's validation instructions.
- Identify and record:
  - the writable repository and handoff/backlog location;
  - the item or slice identifier;
  - the build-order or backlog source;
  - prerequisites and completion criteria;
  - the exact allowed and excluded paths;
  - focused test, full test, type-check, build, and browser-validation commands;
  - progress and evidence locations;
  - commit and remote-push policy.
- Never push to a remote. Follow the repository's commit policy. If the policy requires leaving changes uncommitted, preserve the working tree and stop; do not improvise.
- Never change branches or absorb unrelated working-tree changes.

## 2. Pick the work

- Exactly one item per run is the default.
- With an item ID argument: use it.
- With `next` or no argument: take the first incomplete item in build order and skip items that are already complete or blocked.
- Before starting, verify that an item is not already complete in code or in the progress record.
- Honor dependencies and stated statuses. If a prerequisite is missing, the item is out of scope, or its status disallows implementation:
  - record the reason;
  - skip it;
  - evaluate the next item in order.
- Stop after the configured blocked-item limit or when the backlog is exhausted.
- Batch sibling items only when the user explicitly requests it, and state the combined scope before editing.
- Do not implement items in an explicit permanently-skipped or out-of-scope section.

## 3. Implement

- Read the item requirements and relevant source/reference material.
- Inspect the smallest relevant seam:
  - reusable or existing implementations;
  - adaptable implementations;
  - missing implementation;
  - caller and compatibility constraints.
- Make focused, behavior-aligned edits.
- Follow repository conventions and framework compatibility constraints rather than copying patterns from a reference implementation that do not apply.
- Add or update the nearest tests with the implementation.
- Fix or adjust only what is needed for the selected item.
- Stop and report rather than guessing if requirements conflict, dependencies are ambiguous, or implementation would alter a prohibited contract.

## 4. Validate

Run the configured checks in this order unless the repository defines a better minimum:

1. focused tests for the touched area;
2. the repository's full relevant test suite;
3. build;
4. type-check;
5. browser or environment checks where the item has visual or interactive acceptance criteria;
6. whitespace/diff checks.

Record exact commands, exit codes, test counts, evidence paths, deviations, and open items. Separate pre-existing failures from failures introduced by the touched code. If a baseline is required, compare against the known source commit or a clean worktree.

## 5. Record progress

- Update the project progress checklist with the repository's exact format.
- Update the project evidence or validation record with:
  - item identifier and description;
  - changed files and responsibility;
  - implementation deviations and reasons;
  - focused and broader validation results;
  - browser or manual-check instructions;
  - evidence paths;
  - open items and follow-up needs.
- Make item-to-evidence mapping explicit.
- Resolve any external tracking key only if the project workflow explicitly requires it. Treat external systems as read-only lookup unless the user explicitly requests otherwise.
- Never create, upload, comment, transition, or publish to an external system by default.

## 6. Hand off

Report:

- selected item and final scope;
- changed files and key decisions;
- validation commands and results;
- evidence paths;
- open items or blockers;
- manual-check steps, preconditions, actions, and expected results;
- skipped items and reasons;
- the next item in build order;
- commit status and any required manual follow-up.

Finish with exactly the repository-required commit policy:

- make exactly one local commit for the item if local commits are required;
- stage only touched allowlisted files;
- otherwise leave the approved changes in the working tree and report that state;
- never push or alter a branch.
