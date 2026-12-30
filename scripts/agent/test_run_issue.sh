#!/usr/bin/env bash
# Tests run_issue.sh in a throwaway repo, with a fake `gh` and a fake agent.
# Touches nothing on GitHub.   bash scripts/agent/test_run_issue.sh
#
# shellcheck disable=SC2016 # single-quoted code is run later, on purpose
set -uo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
box="$(mktemp -d)"
trap 'rm -rf "$box"' EXIT
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE
export GIT_CONFIG_GLOBAL="$box/gitconfig" GIT_CONFIG_NOSYSTEM=1
git config --global user.name Test
git config --global user.email test@example.invalid
git config --global init.defaultBranch main

# A GitHub that answers from files.
mkdir "$box/bin"
cat > "$box/bin/gh" <<'EOF'
#!/usr/bin/env bash
case "$1 $2" in
  "issue view") cat "$BOX/issue.json" ;;
  "api graphql") cat "$BOX/history.json" ;;
  "pr list") cat "$BOX/open" ;;
  "pr create") printf '%s\n' "$@" > "$BOX/pr-args"
    while [[ $# -gt 0 ]]; do [[ "$1" != "--body-file" ]] || cp "$2" "$BOX/pr-body"; shift; done ;;
  *) echo "fake gh: unexpected: $*" >&2; exit 1 ;;
esac
EOF
chmod +x "$box/bin/gh"
export BOX="$box" PATH="$box/bin:$PATH"

issue() { # labels(json) body [edited]
  jq -n --argjson l "$1" --arg b "$2" \
    '{title:"feat(checkin): Too unwell to log",body:$b,state:"OPEN",labels:($l|map({name:.}))}' > "$box/issue.json"
  jq -n --arg e "${3:-}" '{data:{repository:{issue:{lastEditedAt:(if $e=="" then null else $e end),
    timelineItems:{nodes:[{createdAt:"2026-02-01T00:00:00Z",label:{name:"agent-ready"}}]}}}}}' > "$box/history.json"
}
fresh() {
  rm -rf "$box/origin" "$box/repo" "$box/trees" "$box"/pr-*
  git init -q --bare "$box/origin"
  git init -q "$box/repo"
  mkdir -p "$box/repo/scripts" "$box/repo/docs/features" "$box/repo/lib"
  cp -R "$here" "$box/repo/scripts/agent"
  printf 'Feature: x\n\n  Scenario: Agreed thing\n    Given a\n\n  @unverified\n  Scenario: Unagreed thing\n    Given b\n' \
    > "$box/repo/docs/features/daily.feature"
  touch "$box/repo/lib/.keep" # git doesn't track empty folders
  git -C "$box/repo" add -A
  git -C "$box/repo" commit -qm start
  git -C "$box/repo" remote add origin "$box/origin"
  git -C "$box/repo" push -q origin main
  echo 0 > "$box/open"
  issue '["agent-ready"]' 'Build "Agreed thing" in docs/features/daily.feature'
}
good='cat > "$BOX/prompt"; echo "void a() {}" > lib/a.dart; git add -A; git commit -qm work; echo "Added a."'

fails=0
check() { # name, expected exit (0/1), text expected in the output, args...
  local name="$1" want="$2" text="$3"; shift 3
  local out got=0
  out="$(AGENT_WORKTREES="$box/trees" AGENT_CMD="${agent:-$good}" REVIEW_CMD="${review:-cat > /dev/null; echo No problems found.}" \
    AGENT_VERIFY="${verify:-true}" bash "$box/repo/scripts/agent/run_issue.sh" "$@" 2>&1)" || got=1
  if [[ $got == "$want" && "$out" == *"$text"* ]]; then echo "ok    $name"
  else echo "FAIL  $name (exit $got)"; printf '%s\n' "$out" | sed 's/^/      /'; fails=$((fails + 1)); fi
}
expect() { if eval "$2"; then echo "ok    $1"; else echo "FAIL  $1"; fails=$((fails + 1)); fi; }

fresh; check "opens a draft PR" 0 "Draft PR" 131
expect "it is a draft with the agent-pr label" 'grep -qx -- --draft "$box/pr-args" && grep -qx agent-pr "$box/pr-args"'
expect "the body has both agents' words" 'grep -q "Added a." "$box/pr-body" && grep -q "No problems found." "$box/pr-body"'
expect "the agent was given the rules and the issue" 'grep -q "working-here.md" "$box/prompt" && grep -q "Agreed thing" "$box/prompt"'
expect "the branch was pushed, main wasn't" '[[ $(git -C "$box/origin" rev-list --count main) == 1 ]] && git -C "$box/origin" show-ref -q refs/heads/feature/131-too-unwell-to-log'
check "refuses a second run of the same issue" 1 "already on GitHub" 131

fresh; check "--check starts nothing" 0 "can start" 131 --check
expect "no worktree was made" '[[ ! -e "$box/trees" ]]'
fresh; check "--no-pr doesn't push" 0 "not pushed" 131 --no-pr
expect "nothing reached GitHub" '[[ ! -e "$box/pr-args" ]] && [[ $(git -C "$box/origin" branch | wc -l) -eq 1 ]]'

fresh; issue '["enhancement"]' 'docs/features/daily.feature'
check "needs the label" 1 "isn't labelled" 131
fresh; issue '["agent-ready"]' 'docs/features/daily.feature' 2026-03-01T00:00:00Z
check "stops if edited after the label" 1 "edited after" 131
fresh; issue '["agent-ready"]' 'docs/features/daily.feature Agreed thing' 2026-01-01T00:00:00Z
check "an edit before the label is fine" 0 "can start" 131 --check
fresh; issue '["agent-ready"]' 'Unagreed thing, docs/features/daily.feature'
check "stops on an unverified scenario" 1 "still @unverified" 131
fresh; issue '["agent-ready"]' 'Do something nice'
check "a feature must name its spec" 1 "names no docs/features" 131
fresh; issue '["agent-ready","bug"]' 'It crashes'
check "a bug needn't" 0 "fix/131-" 131 --check
fresh; echo 2 > "$box/open"
check "stops when reviews are waiting" 1 "already waiting" 131

fresh; agent='cat >/dev/null; echo "Already done."' check "agent commits nothing" 1 "committed nothing" 131
fresh; agent='cat >/dev/null; echo x > lib/a.dart' check "agent leaves loose changes" 1 "uncommitted" 131
fresh; agent='cat >/dev/null; mkdir -p .github; echo x > .github/a; git add -A; git commit -qm x' check "agent edits CI" 1 "only a person should" 131
fresh; agent='cat >/dev/null; grep -v @unverified docs/features/daily.feature > t; mv t docs/features/daily.feature; git add -A; git commit -qm x' \
  check "agent approves its own spec" 1 "removed an @unverified tag" 131
fresh; agent='cat >/dev/null; seq 700 > lib/a.dart; git add -A; git commit -qm x' check "too big to review" 1 "Split the issue" 131
fresh; agent='cat >/dev/null; mkdir -p test; seq 700 > test/a_test.dart; git add -A; git commit -qm x' check "tests don't count towards size" 0 "Draft PR" 131
fresh; verify='false' check "failing checks stop it" 1 "checks failed" 131
expect "and nothing was pushed" '[[ ! -e "$box/pr-args" ]]'
fresh; review='cat >/dev/null; echo x > lib/b.dart' check "reviewer may not write" 1 "reviewer changed" 131

echo
if (( fails )); then echo "$fails failed"; exit 1; fi
echo "All passed"
