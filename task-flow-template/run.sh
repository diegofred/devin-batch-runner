#!/usr/bin/env bash

set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="${TASK_FLOW_CONFIG:-$SCRIPT_DIR/config.env}"

if [[ ! -f "$CONFIG_FILE" ]]; then
  printf 'ERROR: Configuration file not found: %s\n' "$CONFIG_FILE" >&2
  exit 1
fi

# shellcheck source=/dev/null
source "$CONFIG_FILE"

TASK_NAME="${TASK_NAME:-Unnamed task flow}"
DEFAULT_ARGUMENT="${DEFAULT_ARGUMENT:-next}"
MAX_SESSIONS="${MAX_SESSIONS:-1}"
SESSION_DELAY_SECONDS="${SESSION_DELAY_SECONDS:-0}"
LOG_DIR="${LOG_DIR:-logs}"
STATE_DIR="${STATE_DIR:-state}"
COMMIT_FORMAT="${COMMIT_FORMAT:-}"
RECOVERY_PROMPT="${RECOVERY_PROMPT:-}"
EMAIL_TO="${EMAIL_TO:-}"
SLACK_WEBHOOK_URL="${SLACK_WEBHOOK_URL:-}"
if ! declare -p READ_WRITE_REPOSITORIES >/dev/null 2>&1; then
  READ_WRITE_REPOSITORIES=()
fi
if ! declare -p READ_ONLY_REPOSITORIES >/dev/null 2>&1; then
  READ_ONLY_REPOSITORIES=()
fi

if [[ "$LOG_DIR" != /* ]]; then
  LOG_DIR="$SCRIPT_DIR/$LOG_DIR"
fi
if [[ "$STATE_DIR" != /* ]]; then
  STATE_DIR="$SCRIPT_DIR/$STATE_DIR"
fi

RUN_ID="$(date '+%Y%m%d_%H%M%S')"
SUMMARY_FILE="$LOG_DIR/batch_${RUN_ID}_summary.log"
START_ARGUMENT="${*:-$DEFAULT_ARGUMENT}"
SESSION=0
COMPLETED=0
STOP_REASON=""

log() {
  local message="[$(date '+%Y-%m-%d %H:%M:%S')] $*"
  printf '%s\n' "$message" | tee -a "$SUMMARY_FILE" ||
    printf '%s\n' "$message" >&2
}

die() {
  STOP_REASON="$*"
  log "ERROR: $STOP_REASON"
  exit 1
}

count_progress() {
  local count status
  count="$(grep -Ec -- "$PROGRESS_PATTERN" "$PROGRESS_FILE")" || status="$?"
  if [[ "${status:-0}" != 0 && "${status:-0}" != 1 ]]; then
    return "$status"
  fi
  printf '%s\n' "${count:-0}"
}

progress_snapshot() {
  grep -E -- "$PROGRESS_PATTERN" "$PROGRESS_FILE" || true
}

notify() {
  local exit_code="$1"
  local status="finished"
  local message
  local subject

  if (( exit_code != 0 )); then
    status="failed"
  fi

  message="Task flow '$TASK_NAME' $status (exit code $exit_code). Sessions: $SESSION; completed items: $COMPLETED. Stop reason: ${STOP_REASON:-${status}}. Summary: $SUMMARY_FILE"
  subject="Task flow $status: $TASK_NAME"

  if [[ -n "$EMAIL_TO" ]]; then
    local mail_command=""
    if command -v mail >/dev/null 2>&1; then
      mail_command="$(command -v mail)"
    elif command -v mailx >/dev/null 2>&1; then
      mail_command="$(command -v mailx)"
    fi

    if [[ -n "$mail_command" ]]; then
      if ! printf '%s\n' "$message" | "$mail_command" -s "$subject" "$EMAIL_TO"; then
        log "WARN: Email notification failed."
      fi
    else
      log "WARN: Email notification skipped; neither mail nor mailx is installed."
    fi
  fi

  if [[ -n "$SLACK_WEBHOOK_URL" ]]; then
    if command -v curl >/dev/null 2>&1 && command -v jq >/dev/null 2>&1; then
      local payload
      if ! payload="$(jq -n --arg text "$message" '{text: $text}')"; then
        log "WARN: Could not build Slack notification payload."
      elif ! printf 'url = "%s"\n' "$SLACK_WEBHOOK_URL" |
        curl --config - --silent --show-error --fail --max-time 10 \
          -H 'Content-Type: application/json' \
          --data "$payload" >/dev/null; then
        log "WARN: Slack notification failed."
      fi
    else
      log "WARN: Slack notification skipped; curl and jq are required."
    fi
  fi
}

on_exit() {
  local exit_code="$?"
  trap - EXIT
  if [[ -n "${SUMMARY_FILE:-}" ]]; then
    notify "$exit_code"
  fi
  exit "$exit_code"
}

trap on_exit EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

mkdir -p "$LOG_DIR" "$STATE_DIR" ||
  die "Could not create log or state directories."

[[ -n "${DEVIN_MODEL:-}" ]] || die "Set DEVIN_MODEL in config.env."
[[ -n "${DEVIN_PERMISSION_MODE:-}" ]] ||
  die "Set DEVIN_PERMISSION_MODE in config.env."
[[ -n "${SKILL_NAME:-}" ]] || die "Set SKILL_NAME in config.env."
[[ -n "${PROGRESS_FILE:-}" ]] || die "Set PROGRESS_FILE in config.env."
[[ -n "${PROGRESS_PATTERN:-}" ]] ||
  die "Set PROGRESS_PATTERN in config.env."

validate_repository() {
  local repo="$1"
  local mode="$2"

  [[ -d "$repo" ]] || die "$mode repository not found: $repo"
  git -C "$repo" rev-parse --show-toplevel >/dev/null 2>&1 ||
    die "$mode path is not a Git repository: $repo"

  if [[ "$mode" == "READ/WRITE" ]] &&
    [[ -n "$(git -C "$repo" status --porcelain)" ]]; then
    die "Working tree is not clean: $repo"
  fi
}

(( ${#READ_WRITE_REPOSITORIES[@]} > 0 )) ||
  die "Configure at least one READ_WRITE_REPOSITORIES entry."
[[ -f "$PROGRESS_FILE" ]] || die "Progress file not found: $PROGRESS_FILE"
[[ "$MAX_SESSIONS" =~ ^[1-9][0-9]*$ ]] ||
  die "MAX_SESSIONS must be a positive integer."
[[ "$SESSION_DELAY_SECONDS" =~ ^[0-9]+$ ]] ||
  die "SESSION_DELAY_SECONDS must be a non-negative integer."
if grep -E -- "$PROGRESS_PATTERN" "$PROGRESS_FILE" >/dev/null 2>&1; then
  :
else
  pattern_status="$?"
  [[ "$pattern_status" == 1 ]] ||
    die "Invalid PROGRESS_PATTERN: $PROGRESS_PATTERN"
fi

for repo in "${READ_WRITE_REPOSITORIES[@]}"; do
  validate_repository "$repo" "READ/WRITE"
done
for repo in "${READ_ONLY_REPOSITORIES[@]}"; do
  validate_repository "$repo" "READ-ONLY"
done

command -v git >/dev/null 2>&1 || die "Git not found."
command -v devin >/dev/null 2>&1 || die "Devin CLI not found."

log "Checking Devin model: $DEVIN_MODEL"
MODEL_LIST="$(devin models list --format json)" ||
  die "Could not retrieve Devin models."
grep -Fq -- "$DEVIN_MODEL" <<< "$MODEL_LIST" ||
  die "Configured model unavailable: $DEVIN_MODEL"

log "Starting task flow: $TASK_NAME"
log "Skill: $SKILL_NAME"
log "Writable repositories: ${READ_WRITE_REPOSITORIES[*]}"
log "Read-only repositories: ${READ_ONLY_REPOSITORIES[*]:-(none)}"
log "Maximum sessions: $MAX_SESSIONS"

while (( SESSION < MAX_SESSIONS )); do
  SESSION=$((SESSION + 1))
  SESSION_ID="$(printf '%03d' "$SESSION")"
  SESSION_LOG="$LOG_DIR/${RUN_ID}_session_${SESSION_ID}.log"
  SESSION_ARGUMENT="$DEFAULT_ARGUMENT"
  if (( SESSION == 1 )); then
    SESSION_ARGUMENT="$START_ARGUMENT"
  fi

  BEFORE_COUNT="$(count_progress)"
  BEFORE_SNAPSHOT="$STATE_DIR/progress_before_${SESSION_ID}.txt"
  progress_snapshot > "$BEFORE_SNAPSHOT"

  PROMPT=$(cat <<EOF
Invoke ONLY this existing Devin skill:

${SKILL_NAME}

Argument: ${SESSION_ARGUMENT}

This session may complete exactly ONE work item. Follow the skill's
instructions, constraints, validation and documentation requirements. Do not
continue to another item. If no item can be processed, explain why and stop.

REPOSITORIES:
READ/WRITE:
$(printf '%s\n' "${READ_WRITE_REPOSITORIES[@]}")
READ-ONLY:
$(if (( ${#READ_ONLY_REPOSITORIES[@]} )); then printf '%s\n' "${READ_ONLY_REPOSITORIES[@]}"; else printf '%s\n' '(none)'; fi)

PROGRESS FILE:
${PROGRESS_FILE}

GIT RULES:
- Never push.
- Follow the skill's commit policy unless the runner applies the configured
  commit format after this session.
- Keep changes limited to the single selected item.

FINAL RESPONSE:
Report the selected item, changed repositories/files, validation results,
progress update, blockers, and whether exactly one item was completed.
EOF
)

  log "Session $SESSION_ID / $MAX_SESSIONS; argument: $SESSION_ARGUMENT"
  set +e
  devin \
    --model "$DEVIN_MODEL" \
    --permission-mode "$DEVIN_PERMISSION_MODE" \
    -p "$PROMPT" \
    2>&1 | tee "$SESSION_LOG"
  DEVIN_EXIT_CODE="${PIPESTATUS[0]}"
  set -e

  AFTER_COUNT="$(count_progress)"
  PROGRESS=$((AFTER_COUNT - BEFORE_COUNT))
  log "Session exit code: $DEVIN_EXIT_CODE; progress delta: $PROGRESS"

  if (( DEVIN_EXIT_CODE != 0 )); then
    die "Devin session $SESSION_ID failed."
  fi

  if (( PROGRESS > 1 )) && [[ -n "$RECOVERY_PROMPT" ]]; then
    RECOVERY_LOG="$LOG_DIR/${RUN_ID}_session_${SESSION_ID}_recovery.log"
    RECOVERY_PROMPT_TEXT=$(cat <<EOF
Invoke ONLY this existing Devin skill:

${SKILL_NAME}

RECOVERY MODE: The previous session completed more than one progress item.
Evaluate which item(s) represent the actual intended change and apply the
appropriate change so exactly one item remains completed relative to the
pre-session state. Preserve unrelated pre-existing work. Review the working
tree and progress file before acting.

RECOVERY INSTRUCTION:
${RECOVERY_PROMPT}

COMPLETED ITEMS BEFORE THE FIRST SESSION:
$(cat "$BEFORE_SNAPSHOT")

COMPLETED ITEMS NOW:
$(progress_snapshot)

Repositories and progress file:
READ/WRITE: $(printf '%s; ' "${READ_WRITE_REPOSITORIES[@]}")
READ-ONLY: $(printf '%s; ' "${READ_ONLY_REPOSITORIES[@]}")
PROGRESS FILE: ${PROGRESS_FILE}

Do not push. Report the retained item, changes made, validation, and any
remaining ambiguity. Stop after recovery; do not begin another item.
EOF
)
    log "Multiple items detected; launching configured recovery prompt."
    set +e
    devin \
      --model "$DEVIN_MODEL" \
      --permission-mode "$DEVIN_PERMISSION_MODE" \
      -p "$RECOVERY_PROMPT_TEXT" \
      2>&1 | tee "$RECOVERY_LOG"
    RECOVERY_EXIT_CODE="${PIPESTATUS[0]}"
    set -e

    (( RECOVERY_EXIT_CODE == 0 )) ||
      die "Recovery session $SESSION_ID failed."

    AFTER_COUNT="$(count_progress)"
    PROGRESS=$((AFTER_COUNT - BEFORE_COUNT))
    log "Progress delta after recovery: $PROGRESS"
  fi

  if (( PROGRESS == 0 )); then
    STOP_REASON="No progress detected; backlog may be exhausted or blocked."
    log "STOP: $STOP_REASON"
    break
  fi
  if (( PROGRESS < 0 )); then
    die "Progress count decreased during session $SESSION_ID."
  fi
  if (( PROGRESS > 1 )); then
    die "More than one progress item remains completed; no commit was made."
  fi

  COMPLETED=$((COMPLETED + 1))
  log "Exactly one item completed."

  if [[ -n "$COMMIT_FORMAT" ]]; then
    ITEM="$(diff -u "$BEFORE_SNAPSHOT" <(progress_snapshot) |
      sed -n '/^+[^+]/s/^+//p' | tail -1 || true)"
    [[ -n "$ITEM" ]] || die "Could not identify the newly completed item."
    COMMIT_MESSAGE="${COMMIT_FORMAT//\{item\}/$ITEM}"

    for repo in "${READ_WRITE_REPOSITORIES[@]}"; do
      if [[ -n "$(git -C "$repo" status --porcelain)" ]]; then
        git -C "$repo" add -A ||
          die "Could not stage changes in $repo."
        git -C "$repo" diff --cached --quiet &&
          die "No staged changes to commit in $repo."
        git -C "$repo" commit -m "$COMMIT_MESSAGE" ||
          die "Could not commit changes in $repo."
        log "Committed in $repo: $COMMIT_MESSAGE"
      fi
    done
  fi

  if (( SESSION < MAX_SESSIONS )) && (( SESSION_DELAY_SECONDS > 0 )); then
    log "Waiting ${SESSION_DELAY_SECONDS}s before next session."
    sleep "$SESSION_DELAY_SECONDS"
  fi
done

log "Task flow finished. Sessions: $SESSION; completed items: $COMPLETED."
log "Stop reason: ${STOP_REASON:-session limit reached or task finished}."
