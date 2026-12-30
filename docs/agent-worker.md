# Agent worker

`scripts/agent/run_issue.sh` takes one agreed issue to a draft PR using
whichever coding agent you have. It runs on your machine, when you start it.

```bash
bash scripts/agent/run_issue.sh 131 --check   # may this issue start?
bash scripts/agent/run_issue.sh 131 --no-pr   # do the work, don't push
bash scripts/agent/run_issue.sh 131           # do the work, open a draft PR
```

It needs `gh` (signed in), `jq`, Flutter and an agent. Once per repo:

```bash
gh label create agent-ready -R Health-Flare/app -d "Agreed, and an agent may build it"
gh label create agent-pr -R Health-Flare/app -d "Opened by the agent worker"
```

## What you do

1. Agree the scenarios and remove their `@unverified` tags.
2. Write the issue so it names the `.feature` file and the scenarios.
3. Read the issue, then add `agent-ready`. That approves the text as it is.
   If anyone edits it afterwards, the worker stops until you label it again.
4. Review the draft PR, check it on a device, and merge it.

## When it stops

- The issue isn't labelled, was edited since, or names a scenario that is
  still `@unverified`.
- Two agent PRs are already open. Review is the slow part, so more output
  wouldn't help.
- The agent changed CI, hooks, scripts or the guides, or removed an
  `@unverified` tag.
- The change is over 600 lines without tests and generated code.
- `scripts/verify.sh` fails. The script runs it itself.

The worktree stays, so you can finish the work by hand or start again:

```bash
git worktree remove --force ../healthflare-wt/<name> && git branch -D <branch>
```

## Using another agent

The agent is any command that reads a prompt on stdin and works in the
current folder. The default is Claude Code.

```bash
AGENT_CMD='codex exec --full-auto -' REVIEW_CMD='codex exec --sandbox read-only -' \
  bash scripts/agent/run_issue.sh 131
```

`AGENT_MAX_OPEN` and `AGENT_MAX_LINES` change the limits.

## What this doesn't protect you from

It isn't a sandbox. Tests the agent writes run as you, with your files and
your `gh` login. That's why only issues a maintainer has read may start. Don't
run it from GitHub Actions on issue events, or on a self-hosted runner
attached to a public repo, without isolating it first.

`bash scripts/agent/test_run_issue.sh` tests the worker with a fake GitHub and
a fake agent.
