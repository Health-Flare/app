#!/usr/bin/env bash
# Takes one issue labelled `agent-ready` to a draft PR, with any coding agent.
# Guide: docs/agent-worker.md
#
#   bash scripts/agent/run_issue.sh 131            # the whole thing
#   bash scripts/agent/run_issue.sh 131 --check    # may this issue start?
#   bash scripts/agent/run_issue.sh 131 --no-pr    # stop before pushing
#
# The agent writes code and commits. This script does everything that
# touches GitHub, and runs the checks itself instead of trusting a report.
# It never merges.
set -euo pipefail

REPO="${AGENT_REPO:-Health-Flare/app}"
MAX_OPEN="${AGENT_MAX_OPEN:-2}"      # agent PRs waiting for review
MAX_LINES="${AGENT_MAX_LINES:-600}"  # changed, without tests or generated code
VERIFY="${AGENT_VERIFY:-bash scripts/verify.sh}"

# Any command that reads a prompt on stdin and works in the current folder.
AGENT_CMD="${AGENT_CMD:-claude -p --permission-mode acceptEdits --allowedTools 'Read,Edit,Write,Grep,Glob,Bash(flutter:*),Bash(dart:*),Bash(bash scripts/:*),Bash(git status:*),Bash(git diff:*),Bash(git log:*),Bash(git add:*),Bash(git commit:*)'}"
REVIEW_CMD="${REVIEW_CMD:-claude -p --allowedTools 'Read,Grep,Glob'}"

die() { printf 'Stopped: %s\n' "$*" >&2; exit 1; }
say() { printf '\n== %s\n' "$*"; }

issue="${1:-}"; mode="${2:-}"
[[ "$issue" =~ ^[0-9]+$ ]] || die "usage: run_issue.sh <issue number> [--check|--no-pr]"
case "$mode" in ""|--check|--no-pr) ;; *) die "unknown option $mode" ;; esac

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$root"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# ---- May this issue start? -------------------------------------------------
say "Checking #$issue"
gh issue view "$issue" -R "$REPO" --json title,body,labels,state > "$tmp/issue.json"
field() { jq -r "$1" "$tmp/issue.json"; }

[[ "$(field .state)" == "OPEN" ]] || die "#$issue is not open."
field '.labels[].name' | grep -qx 'agent-ready' \
  || die "#$issue isn't labelled agent-ready. A maintainer adds that."

# The label approves the text as it was then. Anyone can file an issue and
# edit it later, and that text becomes the agent's instructions.
# shellcheck disable=SC2016 # GraphQL variables, not shell ones
gh api graphql -F n="$issue" -f o="${REPO%/*}" -f r="${REPO#*/}" -f query='
  query($o:String!,$r:String!,$n:Int!){repository(owner:$o,name:$r){issue(number:$n){
    lastEditedAt
    timelineItems(itemTypes:LABELED_EVENT,last:50){nodes{... on LabeledEvent{createdAt label{name}}}}
  }}}' > "$tmp/history.json"
labelled="$(jq -r '[.data.repository.issue.timelineItems.nodes[]|select(.label.name=="agent-ready").createdAt]|max // ""' "$tmp/history.json")"
edited="$(jq -r '.data.repository.issue.lastEditedAt // ""' "$tmp/history.json")"
[[ -n "$labelled" ]] || die "can't tell when #$issue was labelled agent-ready."
if [[ -n "$edited" && "$edited" > "$labelled" ]]; then
  die "#$issue was edited after it was labelled. Read it again, then remove and re-add agent-ready."
fi

open="$(gh pr list -R "$REPO" --state open --label agent-pr --limit 100 --json number --jq length)"
(( open < MAX_OPEN )) || die "$open agent PRs are already waiting for review (limit $MAX_OPEN)."

git fetch -q origin main
field .body > "$tmp/body.md"
if ! grep -qE 'docs/features/[a-z_-]+\.feature' "$tmp/body.md" \
  && ! field '.labels[].name' | grep -qx bug; then
  die "#$issue names no docs/features/*.feature file, so there's no agreed behaviour to build."
fi
# Scenarios no person has agreed to yet, in the files the issue names.
while read -r file; do
  [[ -n "$file" ]] || continue
  git show "origin/main:$file" > "$tmp/spec" 2>/dev/null \
    || die "#$issue names $file, which isn't on main."
  awk '/^[[:space:]]*@unverified/{p=1;next} p&&/^[[:space:]]*Scenario/{sub(/^[^:]*:[[:space:]]*/,"");print} {p=0}' \
    "$tmp/spec" > "$tmp/unverified"
  while read -r name; do
    if grep -qF -- "$name" "$tmp/body.md"; then
      die "\"$name\" in $file is still @unverified."
    fi
  done < "$tmp/unverified"
done < <(grep -oE 'docs/features/[a-z_-]+\.feature' "$tmp/body.md" | sort -u)

title="$(field .title)"
kind=feature
if field '.labels[].name' | grep -qx bug; then kind=fix; fi
slug="$(printf '%s' "$title" | sed -E 's/^[a-z]+(\([^)]*\))?: *//' | tr '[:upper:]' '[:lower:]' \
  | sed -E 's/[^a-z0-9]+/-/g; s/^-|-$//g' | cut -c1-40 | sed 's/-$//')"
branch="$kind/$issue-$slug"
tree="${AGENT_WORKTREES:-$root/../healthflare-wt}/$issue-$slug"
if [[ -n "$(git ls-remote --heads origin "refs/heads/$kind/$issue-*")" ]]; then
  die "a branch for #$issue is already on GitHub. Pick that up instead."
fi
echo "#$issue can start: $branch"
[[ "$mode" != "--check" ]] || exit 0

# ---- Build -----------------------------------------------------------------
say "Worktree $tree"
[[ ! -e "$tree" ]] || die "$tree already exists."
git worktree add -q -b "$branch" "$tree" origin/main
cd "$tree"
base="$(git rev-parse HEAD)"
prompts="$root/scripts/agent"

say "Agent at work"
{ cat "$prompts/implement.md"; printf '\n# Issue #%s: %s\n\n' "$issue" "$title"; cat "$tmp/body.md"; } \
  | bash -c "$AGENT_CMD" | tee "$tmp/agent.md"

# ---- Don't take its word for it --------------------------------------------
say "Checking the work"
keep="The work is in $tree."
[[ -z "$(git status --porcelain)" ]] || die "the agent left uncommitted changes. $keep"
[[ "$(git rev-parse --abbrev-ref HEAD)" == "$branch" ]] || die "the agent changed branch. $keep"
[[ "$(git rev-parse HEAD)" != "$base" ]] || die "the agent committed nothing. Its answer is above. $keep"

# It must not change the rules it is checked against.
guarded="$(git diff --name-only "$base" -- .github .githooks scripts AGENTS.md CLAUDE.md docs/working-here.md analysis_options.yaml android/release-signing.sha256)"
[[ -z "$guarded" ]] || die "it changed files only a person should: $(echo "$guarded" | tr '\n' ' ') $keep"
if git diff "$base" -- docs/features | grep -qE '^-[[:space:]]*@unverified'; then
  die "it removed an @unverified tag. Only a person does that. $keep"
fi
lines="$(git diff --numstat "$base" -- . ':!test' ':!integration_test' ':!*.g.dart' ':!pubspec.lock' \
  | awk '$1 != "-" {n += $1 + $2} END {print n + 0}')"
(( lines <= MAX_LINES )) || die "$lines changed lines (limit $MAX_LINES). Split the issue. $keep"

bash -c "$VERIFY" || die "the checks failed. $keep"
[[ -z "$(git status --porcelain)" ]] || die "the checks changed files, so what was tested isn't what's committed. $keep"

# ---- Second opinion --------------------------------------------------------
say "Review"
{ cat "$prompts/review.md"; printf '\n# Issue #%s: %s\n\n' "$issue" "$title"; cat "$tmp/body.md"
  printf '\n# Diff\n\n'; git diff "$base"; } | bash -c "$REVIEW_CMD" | tee "$tmp/review.md"
[[ -z "$(git status --porcelain)" ]] || die "the reviewer changed files. $keep"

# shellcheck disable=SC2016 # Markdown backticks, not commands
{
  printf 'Part of #%s. Written by a coding agent (`scripts/agent/run_issue.sh`), %s lines without tests.\n\n' "$issue" "$lines"
  printf '## What the agent says it did\n\n'; cat "$tmp/agent.md"
  printf '\n\n## Review by a second agent\n\n'; cat "$tmp/review.md"
  printf '\n\n## Checks\n\n`%s` passed on %s. Nothing was checked on a device.\n' "$VERIFY" "$(git rev-parse --short HEAD)"
} > "$tmp/pr.md"

if [[ "$mode" == "--no-pr" ]]; then
  say "Done, not pushed. $keep"
  exit 0
fi

say "Draft PR"
git push -q origin "HEAD:refs/heads/$branch"
gh pr create -R "$REPO" --draft --base main --head "$branch" --label agent-pr \
  --title "$title" --body-file "$tmp/pr.md"
