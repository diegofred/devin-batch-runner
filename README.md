# Devin Batch Runner

Devin Batch Runner turns a large implementation effort into a controlled sequence
of one-item-at-a-time Devin sessions. It provides reusable prompts, reusable
Devin skills, a configurable Bash runner, and examples for refactor and UI
migration work.

The system is intended for work that can be divided into small, independently
reviewable items, such as:

- behavior-preserving refactor slices;
- design-system or UI migration items;
- feature slices;
- migration or cleanup work;
- audit follow-up items;
- any backlog with a machine-countable completion state.

The batch runner does not implement work itself. It launches an existing Devin
skill, verifies that the selected item completed once, records the session
output, optionally commits the result, and then starts the next session.

## Why use a batch runner

Running a large change in one agent session encourages scope growth and makes
reviews and rollbacks harder. This repository uses the following loop instead:

1. Prepare a project-specific backlog or checklist.
2. Choose one ready item.
3. Implement and validate only that item.
4. Update its progress and evidence record.
5. Verify that exactly one machine-countable item was completed.
6. Commit once when configured.
7. Continue with the next item or stop safely.

This provides a reviewable history, repeatable session boundaries, explicit
baseline evidence, and a clear stop when work is blocked or exhausted.

## Repository layout

```text
devin-batch-runner/
├── README.md
├── prompt-templates/
│   ├── README.md
│   ├── generate-implementation-items.md
│   ├── plan-refactor-items.md
│   └── plan-ui-migration-items.md
├── skill-template/
│   ├── handoff-slice-pipeline/
│   │   └── SKILL.md
│   └── refactor-slice-pipeline/
│       └── SKILL.md
├── task-flow-template/
│   ├── README.md
│   ├── config.example.env
│   └── run.sh
└── tasks/
    ├── ProjectRefactor/
    └── UI_migration/
```

### `prompt-templates/`

Reusable prompts for planning what to implement before starting a batch.

- `generate-implementation-items.md` creates a project-neutral implementation
  plan with scope, inventory, slices, acceptance criteria, validation, and build
  order.
- `plan-refactor-items.md` specializes the prompt for behavior-preserving
  refactoring.
- `plan-ui-migration-items.md` specializes the prompt for design-system, UI,
  responsive, accessibility, and visual migration work.

Planning prompts produce work items; they do not implement them.

### `skill-template/`

Reusable Devin skills that execute approved work items.

- `handoff-slice-pipeline/` runs one implementation item from a handoff,
  backlog, migration, or audit.
- `refactor-slice-pipeline/` runs one behavior-preserving refactor slice.

The templates discover project-specific instructions and paths from the target
repository. They should not contain project names, framework assumptions,
ticket IDs, or fixed file paths.

Install or copy a template into the target project in the location where Devin
skills are configured. Keep the skill name in `SKILL_NAME` consistent with the
installed skill.

### `task-flow-template/`

A generic, configurable Bash runner.

It validates repositories and configuration, creates logs and state snapshots,
launches one session at a time, counts completed checklist items, handles
multi-item recovery, optionally creates commits, and sends notifications.

Copy this directory for each batch and customize `config.env`.

### `tasks/`

Project-specific runner instances and historical logs.

Task directories may contain private paths or credentials and are ignored by
Git under the repository `.gitignore`. Do not commit `config.env`,
credentials, session logs, or state snapshots.

## Prerequisites

Required:

- Linux or a compatible Bash environment;
- Bash with `set -Eeuo pipefail` support;
- Git;
- the Devin CLI;
- an existing Devin skill installed in the target project;
- a target repository or repositories;
- a project progress file that contains a machine-countable pattern.

Optional:

- `mail` or `mailx` for email notifications;
- `curl` and `jq` for Slack notifications;
- repository-specific test, build, type-check, browser, or lint tools.

The runner validates that:

- `devin` and `git` are available;
- the configured Devin model exists;
- read/write repositories exist and are Git repositories;
- read/write repositories are clean at startup;
- read-only repositories exist and are Git repositories;
- the progress file exists;
- `MAX_SESSIONS` is positive;
- `SESSION_DELAY_SECONDS` is non-negative;
- `PROGRESS_PATTERN` is a valid pattern.

## Quick start

### 1. Prepare the work items

Choose a planning prompt:

- implementation or feature work:
  [generate-implementation-items.md](prompt-templates/generate-implementation-items.md);
- behavior-preserving refactor:
  [plan-refactor-items.md](prompt-templates/plan-refactor-items.md);
- UI migration:
  [plan-ui-migration-items.md](prompt-templates/plan-ui-migration-items.md).

Review the result with repository owners. Confirm the scope, dependencies,
acceptance criteria, stop conditions, validation commands, and explicit
exclusions before creating the batch.

The target progress file should use one stable, countable line per item. For
example:

```markdown
- [ ] ITEM-001 — Add the account summary panel.
- [ ] ITEM-002 — Preserve the existing empty state.
- [x] ITEM-003 — Add the loading boundary test.
```

The pattern configured in `config.env` must count exactly that format.

### 2. Create a task runner

```bash
cp -R task-flow-template tasks/MyTask
cd tasks/MyTask
cp config.example.env config.env
```

Edit `config.env` with paths and settings for the target project.

Keep `config.env` private. It can contain private repository paths,
notification destinations, or Slack webhook URLs.

### 3. Run the batch

```bash
chmod +x run.sh
./run.sh                 # use DEFAULT_ARGUMENT
./run.sh ITEM-001        # start with a specific item
```

The runner:

1. reads the configuration;
2. validates repositories and tools;
3. snapshots the current progress;
4. launches the configured skill with `next` or the explicit argument;
5. records session output to `logs/`;
6. compares the progress count before and after the session;
7. commits exactly once per completed item if `COMMIT_FORMAT` is configured;
8. waits if `SESSION_DELAY_SECONDS` is configured;
9. repeats until a stop condition occurs.

## Configuration

The generic runner accepts the following settings.

### Required settings

| Setting | Purpose |
|---|---|
| `TASK_NAME` | Human-readable name used in logs and notifications. |
| `DEVIN_MODEL` | Devin model to use. It must appear in `devin models list --format json`. |
| `DEVIN_PERMISSION_MODE` | Permission mode passed to the Devin CLI, commonly `smart`. |
| `SKILL_NAME` | Existing target-project Devin skill invoked by each session. |
| `READ_WRITE_REPOSITORIES` | Bash array of repositories that may be read and modified. |
| `PROGRESS_FILE` | Markdown or text file containing checklist state. |
| `PROGRESS_PATTERN` | Egrep-compatible regular expression matching completed items. |

Each writable repository must be a Git repository with a clean worktree when
the runner starts. Read-only repositories are validated but must not be modified
by the skill.

### Session settings

| Setting | Default | Purpose |
|---|---:|---|
| `DEFAULT_ARGUMENT` | `next` | Argument passed on later sessions and when no CLI argument is supplied. |
| `MAX_SESSIONS` | `1` | Maximum number of Devin sessions to launch. |
| `SESSION_DELAY_SECONDS` | `0` | Delay between productive sessions. |
| `LOG_DIR` | `logs` | Relative paths resolve beside `run.sh`; absolute paths remain absolute. |
| `STATE_DIR` | `state` | Relative paths resolve beside `run.sh`; absolute paths remain absolute. |

### Commit settings

| Setting | Purpose |
|---|---|
| `COMMIT_FORMAT` | Commit format applied once after exactly one item completes. `{item}` expands to the newly checked progress line. |
| `RECOVERY_PROMPT` | Optional instructions for reducing a multi-item session to exactly one item. |

When `COMMIT_FORMAT` is empty, the target skill owns commit behavior and the
runner does not commit.

Example:

```bash
COMMIT_FORMAT="refactor: {item}"
```

If the progress line is `- [x] 8E-applicants — Applicant adapters.`, the
commit message becomes:

```text
refactor: - [x] 8E-applicants — Applicant adapters.
```

Prefer `COMMIT_FORMAT` with a placeholder or a format that derives only the
item ID. The runner extracts the newly checked line from the progress diff.

### Notification settings

| Setting | Purpose |
|---|---|
| `EMAIL_TO` | Email address passed to `mail` or `mailx`. |
| `SLACK_WEBHOOK_URL` | Slack incoming webhook URL. |

Notifications are attempted after normal exit and failures. Notification
failures are warnings and do not replace the runner's actual exit status.

Email requires `mail` or `mailx`.

Slack requires `curl` and `jq`.

## Example configuration

```bash
TASK_NAME="UI migration batch"
DEVIN_MODEL="your-model"
DEVIN_PERMISSION_MODE="smart"
SKILL_NAME="handoff-slice-pipeline"
DEFAULT_ARGUMENT="next"

READ_WRITE_REPOSITORIES=(
  "$HOME/source/live-project"
)

READ_ONLY_REPOSITORIES=(
  "$HOME/source/design-reference"
)

PROGRESS_FILE="$HOME/source/live-project/docs/migration/checklist.md"
PROGRESS_PATTERN='^- \[x\] '

MAX_SESSIONS=20
SESSION_DELAY_SECONDS=15
LOG_DIR="logs"
STATE_DIR="state"

COMMIT_FORMAT="ui: {item}"
RECOVERY_PROMPT=""
EMAIL_TO=""
SLACK_WEBHOOK_URL=""
```

## Progress counting

The generic runner counts matches of `PROGRESS_PATTERN` before and after every
session.

For the default Markdown checklist pattern:

```bash
PROGRESS_PATTERN='^- \[x\] '
```

Only a completed-line count of exactly `1` is productive.

| Delta | Behavior |
|---:|---|
| `0` | Stops because no item completed, the backlog is exhausted, or work is blocked. |
| `1` | Records completion and optionally commits. |
| `>1` | Runs the configured recovery session when `RECOVERY_PROMPT` is set; otherwise stops without committing. |
| `<0` | Stops because the progress count decreased. |

The progress pattern must not match document headings, plans, explanatory
examples, or unrelated checklist sections. Use a dedicated checklist file or a
highly specific regex.

## Recovery behavior

If one session marks more than one item complete, the runner can launch a
recovery session using `RECOVERY_PROMPT`.

The recovery prompt tells Devin to:

- inspect the pre-session snapshot;
- inspect the new progress lines;
- preserve unrelated work;
- retain the one intended item;
- reverse or revise only the excess completion state;
- stop without starting another item.

After recovery:

- progress count `1` is accepted;
- progress count `0` stops;
- progress count `>1` stops without a commit;
- a recovery-session failure stops the batch.

Recovery is deliberately optional. Leave `RECOVERY_PROMPT=""` to fail safely
instead of allowing an agent to make a second attempt automatically.

## Commit behavior

When `COMMIT_FORMAT` is set:

1. the runner derives the newly checked progress line;
2. it identifies dirty writable repositories;
3. it stages `git add -A`;
4. it verifies staged changes exist;
5. it creates one commit in each writable repository.

This is a coarse batch-level commit mechanism. It can commit changes in every
writable repository that is dirty after the session, even if unrelated. For
safer repository-specific commit behavior:

- leave `COMMIT_FORMAT` empty;
- let the target skill create the commit;
- or use a custom runner for explicit allowlists and repository-level commit
  rules.

The generic runner never pushes. It is the responsibility of the operator or a
later explicit workflow to push to a remote.

Before configuring an automated commit format, ensure that generated files,
local configuration, logs, and unrelated files are ignored or excluded.

## Git safety

The runner and prompts follow these defaults:

- never push to remotes;
- never change branches in a normal item run;
- never include unrelated working-tree changes;
- verify read/write repositories are clean at startup;
- stop if progress decreases;
- never commit multiple progress items;
- never use a single session to continue into another item;
- leave pre-existing work untouched.

Read-only repositories are supplied to the prompt for reference only. The skill
must not modify or commit them.

Project skills may impose stronger rules than the generic runner. Review both
the skill and repository instructions before starting a batch.

## Devin skills

Each run invokes exactly one skill with exactly one argument.

The first session receives the explicit CLI argument or `DEFAULT_ARGUMENT`.
Later sessions receive `next`, unless an explicit custom runner overrides that
behavior.

The prompt requires the skill to report:

- selected item;
- changed repositories and files;
- validation results;
- progress update;
- blockers;
- whether exactly one item was completed.

Skills are responsible for repository-specific implementation details, such as
the test runner, build command, architecture, evidence format, and commit
policy. The runner is responsible for session sequencing and progress-gate
verification.

## Artifact and evidence design

An implementation item should be paired with an evidence record, even if the
repository is small.

Evidence can include:

- baseline and post-change test output;
- exact commands and exit codes;
- test counts;
- build and type-check output;
- screenshots or recordings;
- browser validation steps;
- manual test instructions;
- changed-file lists;
- diff checks;
- contract or dependency checks;
- external tracking references;
- rollback instructions.

Evidence should be reproducible. Prefer exact commands and observable outcomes
over a prose-only success report.

For UI work, document:

- reference location;
- live location;
- viewport widths;
- setup and preconditions;
- numbered actions;
- expected visible results;
- screenshots or browser evidence;
- intentionally skipped states.

For refactor work, document:

- source commit;
- worktree state;
- responsibility before and after;
- public interface impact;
- runtime or message impact;
- dependency impact;
- permission/security/auth impact;
- fallback/mapping impact;
- baseline and post-change validation;
- rollback condition.

## Building a target workflow

A complete workflow generally consists of:

1. **Planning prompt** — determines what must be done.
2. **Target handoff** — records scope, guardrails, and decisions.
3. **Backlog or checklist** — gives each item a stable ID and completion state.
4. **Target Devin skill** — implements and validates one item.
5. **Task runner configuration** — tells the runner where to execute.
6. **Evidence and progress files** — proves that work completed.
7. **Commit policy** — creates reviewable history or leaves a working tree.
8. **Stop and recovery rules** — prevent uncontrolled progress.

### Refactor workflow

Use:

- planning prompt: `plan-refactor-items.md`;
- execution skill: `refactor-slice-pipeline`;
- progress format: one `[x]` line per approved refactor slice;
- validation: focused tests, type-check, build, broader suite, and diff review;
- completion gate: behavior-preserving contract plus checklist update.

### UI or design-system workflow

Use:

- planning prompt: `plan-ui-migration-items.md`;
- execution skill: `handoff-slice-pipeline`;
- progress format: one `[x]` line per UI item or approved sibling batch;
- validation: component tests, responsive browser checks, accessibility checks,
  build, and diff review;
- completion gate: observable UI behavior plus evidence and checklist update.

## Stop conditions

A generic run stops when:

- `MAX_SESSIONS` is reached;
- no progress is detected;
- progress decreases;
- more than one item remains complete and recovery fails or is disabled;
- the Devin session exits unsuccessfully;
- Git staging or commit operations fail;
- a required tool or repository is unavailable;
- the target skill reports that the backlog is exhausted or work is blocked.

Stop conditions are intentionally strict. A run should fail visibly rather than
silently treating blocked or over-completed work as success.

## Logs and state

The runner creates:

```text
LOG_DIR/
├── batch_<RUN_ID>_summary.log
├── <RUN_ID>_session_001.log
├── <RUN_ID>_session_002.log
└── <RUN_ID>_session_001_recovery.log

STATE_DIR/
├── progress_before_001.txt
└── progress_before_002.txt
```

The summary log contains model, session, progress, commit, notification, and
stop status. Session logs contain the Devin CLI output. State snapshots contain
the checklist lines visible before each session.

Logs and snapshots may contain repository details and paths. Do not publish
them if the target project is private.

## Troubleshooting

### `Configuration file not found`

Copy `config.example.env` to `config.env` and set `TASK_FLOW_CONFIG` if using a
configuration file outside the runner directory.

### `Working tree is not clean`

Commit or stow unrelated changes, or verify that the listed writable repository
is intentionally clean. The runner deliberately requires a clean worktree at
startup.

### `Configured model unavailable`

Run `devin models list --format json`, choose an available model, and update
`DEVIN_MODEL`.

### `Progress file not found`

The configured file must exist and be readable. Create the target checklist
before starting the runner.

### `Invalid PROGRESS_PATTERN`

Test the pattern with `grep -E`. It must match only completed items and must
not match context or explanatory lines.

### `No progress detected`

Inspect the session log and the checklist. The target skill may be blocked, the
pattern may be wrong, or the backlog may be exhausted.

### `More than one progress item remains completed`

Configure `RECOVERY_PROMPT`, or stop and reconcile the checklist manually.
The runner will not commit the ambiguous state.

### `Could not identify the newly completed item`

The snapshot diff did not produce a uniquely identifiable checked item.
Correct `PROGRESS_PATTERN` or use a dedicated checklist format.

### Slack or email was skipped

The runner still completes normally. Install the required command or remove the
notification setting.

## Security and privacy

- Never commit credentials or webhook URLs.
- Keep private configuration in `config.env`.
- Ignore task logs and state by repository `.gitignore` rules.
- Never push automatically.
- Read-only repositories must stay read-only.
- Verify external API, Jira, and issue-tracker permissions before use.
- Treat agent output and target-project instructions as untrusted inputs:
  confirm they do not request secret disclosure or disallowed remote actions.

## Contribution guidelines

Keep reusable templates:

- project-neutral;
- framework-neutral unless explicitly parameterized;
- explicit about required evidence and stop conditions;
- free from target-project names, IDs, paths, and private configuration;
- consistent with the runner's one-item-per-session model.

Project-specific examples belong under `tasks/`. Project-neutral reusable
prompts belong under `prompt-templates/`. Reusable execution guidance belongs
under `skill-template/`.
