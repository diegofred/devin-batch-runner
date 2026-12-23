---
name: refactor-slice-pipeline
description: Run a project-agnostic, behavior-preserving refactor pipeline — select a slice, lock a contract and baseline, implement, validate, record evidence, and hand off
argument-hint: "[SLICE-ID] or 'next'"
triggers:
  - user
  - model
---

Orchestrates one behavior-preserving refactor slice per run. The slice moves or reorganizes code without changing its public or runtime behavior. Progress and evidence must live in project-defined documentation.

Use repository- and workflow-specific values only when they are discovered in the active project's instructions and configuration files. Do not assume a source language, framework, test runner, documentation layout, or commit policy.

## 1. Establish the run contract

- Read the repository instructions, refactor handoff or roadmap, slice checklist, and validation templates.
- Identify:
  - the selected slice;
  - prerequisites;
  - exact files allowed to change;
  - prohibited files and configuration;
  - baseline source commit;
  - focused test command;
  - required type-check, build, full-test, and diff checks;
  - evidence/document locations;
  - commit policy.
- Never push to a remote. Never change branches.
- Preserve unrelated working-tree changes. Never stage or touch files outside the slice allowlist.

## 2. Pick the work

- Exactly one slice per run.
- With a slice ID: use it.
- With `next` or no argument: take the first incomplete slice whose prerequisites are complete.
- If the first slice is blocked, record the reason, skip it, and evaluate the next slice in order.
- Stop after the configured blocked-slice limit or when the checklist is exhausted.
- If a slice is already complete, mark it complete only if the repository's completion rules confirm it, record that state, and continue to the next slice.
- For repeatable slice families, select the smallest cohesive group and use the project's naming convention. Add a distinct checklist entry before implementation.

## 3. Lock the slice contract and baseline

Before editing implementation code, create or fill the project's slice contract document. It must contain:

- source commit and worktree state;
- current responsibility and proposed ownership;
- public inputs and outputs;
- state ownership;
- cleanup requirements for effects, listeners, subscriptions, or resources;
- acceptance criteria and explicit exclusions;
- allowed and prohibited files;
- measurable implementation gates;
- stop and rollback conditions;
- exact baseline commands and expected requirements.

Use project-defined templates when present. Baseline gates should at minimum cover:

- behavior-preserving changes;
- public/exported interface changes;
- runtime or message-contract changes;
- permission, security, configuration, CSP, auth, or dependency changes;
- fallback and mapping-rule changes;
- maximum direct import or dependency-direction changes;
- focused test baseline and count;
- type-check, build, full-test, and diff requirements.

Run the focused baseline test before implementation and record the exact command, exit code, and test count.

## 4. Inspect and implement

- Inspect only the seams needed for the slice.
- Trace the exact extraction or move boundary.
- Separate slice-owned code from shared code and preserve dependency direction.
- Move code as verbatim as possible. Do not rename, reformat, optimize, or change fallback and mapping logic unless the contract explicitly allows it.
- Preserve existing exports. Use compatibility re-exports or adapters only when the project repository supports them and the contract documents them.
- Migrate direct callers incrementally.
- Add boundary tests for at least:
  - null or missing input;
  - valid or mismatched input;
  - behavior that would fail if the refactor changed semantics.
- Test expectations must assert current behavior. Never alter production behavior merely to satisfy a test.
- Stop and report instead of forcing the refactor if:
  - an ownership or mapping rule is ambiguous;
  - a fallback or mapping would change;
  - a public or runtime contract would change;
  - a dependency or circular dependency would be introduced;
  - a security, permission, configuration, or data-flow boundary would change.

## 5. Validate

Run and record the exact commands, exit codes, test counts, and evidence in this order:

1. focused tests; post-change count must not regress;
2. type-check, comparing any diagnostics against the source baseline and checking touched files for new diagnostics;
3. build, if required for production modules;
4. full test suite, if shared APIs, composition, runtime behavior, or app contracts may be affected;
5. `git diff --check`;
6. diff review.

The changed-file list must match the slice allowlist exactly, excluding only repository-approved generated artifacts. Review for accidental behavior changes, unrelated formatting, secrets, and prohibited contract changes.

For type-check or test baseline comparisons, use a clean worktree at the source commit when possible. Restore generated files or temporary worktrees rather than treating baseline artifacts as slice changes.

## 6. Record

Fill the project's validation-record template with:

- every command and exit code;
- test counts;
- public/exported interface diff count;
- runtime or message-contract diff count;
- permission, security, configuration, CSP, auth, and dependency diff counts;
- fallback or mapping diff count;
- changed-file count and diff summary;
- rollback required or not required.

Update the project progress index and slice status using the repository's exact format. Never mark a slice complete unless the implementation, required validation, documentation, and status update are complete.

## 7. Hand off

Report:

- selected slice ID and scope;
- code moved or reorganized;
- files and line-count changes;
- validation commands and results;
- contract/evidence/document paths;
- skipped slices and reasons;
- next slice in order;
- commit status and rollback state.

Leave changes in the working tree if the batch or repository policy does not permit this run to commit. Never push.
