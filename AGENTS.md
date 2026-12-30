# Agent instructions

This repo's full agent-facing guide is [`CLAUDE.md`](CLAUDE.md): architecture, commands,
conventions, and the rules that matter (offline-first, feature-file-first). It's written for
any AI coding agent working in this repo, not just Claude — Codex, Cursor, Aider, etc. should
read it too. `AGENTS.md` exists as the vendor-neutral entry point several tools look for by
default; it just points here rather than duplicating the content.

For a one-page map of the project before diving into `CLAUDE.md`, see [`llms.txt`](llms.txt).

Read [`docs/working-here.md`](docs/working-here.md) before changing anything. It covers specs,
tests, people's data and pull requests. `bash scripts/verify.sh` runs the checks CI runs.

Rules worth repeating because they're easy to miss skimming a diff:

- This is an **offline-first** app. No new network calls, analytics, or telemetry. The one
  documented exception is opt-in weather capture (see `CLAUDE.md`).
- Behavior changes start in `docs/features/*.feature` (Gherkin). Update the relevant feature
  file as part of the change, not after.
- Never build from a scenario tagged `@unverified`, and never remove that tag yourself. It means
  no person has agreed to it yet.
- Open draft PRs. A person merges and releases.
