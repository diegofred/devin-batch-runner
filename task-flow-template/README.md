# Reusable task flow

This is a configurable Devin batch-runner template. Copy the directory to a
new location for each task; it does not depend on or modify the existing
`tasks/` workflows.

## Configure

```bash
cp config.example.env config.env
```

Edit `config.env`:

- Set `TASK_NAME`, `DEVIN_MODEL`, and the target `SKILL_NAME`.
- Add one or more `READ_WRITE_REPOSITORIES`. Optional
  `READ_ONLY_REPOSITORIES` are included in the prompt but never checked out or
  committed by the runner.
- Set `PROGRESS_FILE` and `PROGRESS_PATTERN` so the runner can verify exactly
  one item was completed per session. The default pattern counts checked
  Markdown checklist lines.
- Optionally set `COMMIT_FORMAT`. It supports `{item}` to insert the newly
  checked progress line. If omitted, the skill's commit policy takes
  precedence and the runner does not make commits.
- Optionally set `RECOVERY_PROMPT` to request a second Devin session when the
  first session completes more than one progress item. The recovery session is
  asked to identify and retain exactly one intended item, then the runner
  verifies the progress delta again. If recovery is unset or does not resolve
  the condition, the run stops without committing.
- Set `EMAIL_TO` to send a completion/failure email through an installed
  `mail` or `mailx` command. Set `SLACK_WEBHOOK_URL` to post to a Slack
  incoming webhook. Either or both can be configured; notifications are
  attempted on normal exit and failures, including signals.

Keep `config.env` private: it may contain a Slack webhook URL or other
environment-specific values. The notification integrations require `curl` and
`jq` for Slack, and `mail` or `mailx` for email. A notification delivery error
is logged but does not hide the task flow's exit status.

## Run

```bash
chmod +x run.sh
./run.sh                 # uses DEFAULT_ARGUMENT
./run.sh specific-item   # passes an explicit argument to the skill
```

All writable repositories must exist, be Git repositories, and have clean
working trees at startup. The flow never pushes. A configured commit format
causes the runner to commit changes in each writable repository after exactly
one progress item is verified; without it, commit behavior is delegated to the
target skill.

Logs and progress snapshots are stored beside the runner in `LOG_DIR` and
`STATE_DIR`.
