# Working in this repo

What you need to make a change here without someone looking over your
shoulder. For people and for coding agents, whichever tool you use.
[CLAUDE.md](../CLAUDE.md) covers the architecture and code patterns.

## Setup and checks

```bash
flutter pub get
bash scripts/setup_hooks.sh   # once per clone
bash scripts/verify.sh        # the checks CI runs, in one command
```

Run `flutter pub get` before `dart format`. Without the packages the
formatter uses other defaults and rewrites files you didn't touch.

`verify.sh` skips golden images outside Linux, because fonts render
differently. CI runs them. To update them, run the `regen-goldens.yaml`
workflow on your branch.

## Before you write code

1. **Look for work that already exists.** Check issues with `--state all`,
   open branches, and the code itself (grep for the UI text and model
   fields). Older issues are often half done, or describe something that
   shipped since. If the issue is wrong, say so in the PR.
2. **Work in a worktree off fresh main**, not in someone's checkout:

   ```bash
   git fetch origin
   git worktree add ../<repo>-wt/<issue>-<slug> -b feature/<issue>-<slug> origin/main
   ```

3. **Read how a sibling feature does it** and extend the shared piece. A
   rule that decides something (upcoming, overdue, active) lives in one
   function that every screen and export calls. Grep for other places that
   work it out again.

## Specs decide what gets built

`docs/features/*.feature` is the source of truth. Order of work: scenario,
failing test, code.

- **Tag every scenario you add or change `@unverified`**, on the line above
  `Scenario:`. It means no person has agreed to it yet.
  `bash scripts/unverified_specs.sh` lists them.
- **Only build from scenarios without the tag.** If the ones you need are
  tagged, stop and list them (file and name) with a recommendation for any
  open decision.
- **Only a maintainer's agreement removes a tag.** An agent never removes
  one because its tests pass.
- Each Gherkin step is one line. A wrapped step is a parse error.

## Tests

- Watch each test fail for the right reason before writing the code: the
  missing behaviour, not a compile or setup error.
- To check that a guard test works, break the code and see it fail. Restore
  from a copy; `git checkout <file>` also drops your uncommitted work.
- Pass "now" in. Never call `DateTime.now()` inside a rule under test.
- Don't open a real database inside a `testWidgets` body. It hangs with no
  output. Open it in `setUp`.
- In tests, load Isar with `initializeIsarCoreForTests()`
  (`test/helpers/isar_core.dart`) and open it in `isarTestDir`
  (`test/helpers/isar_test_dir.dart`). Calling `Isar.initializeIsarCore`
  directly fails at random when test files run in parallel.
- Screens that load data: use fixed `pump(...)` calls. `SettingsScreen`
  never settles, so `pumpAndSettle` times out.
- After an `await` in a notifier, check `if (!ref.mounted) return;` before
  setting `state`.

## Running the app

**Don't use `flutter run -d macos` to look at a change.** It opens the real
app data on that Mac. Use an Android emulator, a fresh iOS simulator, or
`-d chrome` for colours and layout. Never clear an app's data folder to get
a clean screen.

## People's data

This is someone's health history, often the only copy.

- **No path may lose data.** Do a multi-step change in one transaction. If a
  precondition fails, throw before writing anything.
- **Say what will be lost before it happens**, in a dialog with Cancel.
- **An error message must be true.** If it says "your data is still here",
  test that the data still opens after that failure.
- **Store readings as entered.** Convert units only for display.
- **The person has the final say** over anything the app works out. Keep
  the rule as the default and store their override, not a derived value.
- **Never apply someone else's delete silently.** A delete arriving from a
  backup merge or another device is a question, and the default is keep.
- **A new stored field has to survive a backup.** Carry it through export,
  "replace" and "merge" imports, and test the round trip.

## Changing what's stored

1. Edit the model in both `lib/data/models/` and `scripts/isar_codegen/lib/`.
2. `bash scripts/generate_isar.sh`, then `dart format lib/data`.
3. Bump `_targetVersion` in `MigrationRunner` and add a version block. A
   field missing from an old row reads as `false` or the smallest integer,
   not your Dart default, so store the "off" state or use a nullable field.
4. Carry the field through the provider's `update` and
   `ImportService._importX`. Both copy field by field, so one you leave out
   is dropped without an error.
5. Update the version numbers the tests expect, one at a time. Some tests
   seed an old version on purpose.

[testing/upgrades.md](testing/upgrades.md) covers upgrades from real releases.

## Changelog

A change people will notice adds a file under `changes/`
([how](../changes/README.md)). Don't edit `CHANGELOG.md`.

## Pull requests

- One change per PR. Aim for under about 400 lines, not counting tests and
  generated code. PRs over 1,000 lines have sat for months.
- The body says what changes for the person using the app, the design choice
  and why, the tests added, what you ran, and **what you did not check**
  (device behaviour, usually).
- Say `Closes #N` only if the whole issue is done, otherwise `Part of #N`.
- Don't force-push a branch someone else may have. Fetch first, then add a
  commit or merge main in.
- **After merging main into an old branch, run the checks again.** "No
  conflicts" only means the text merged. It doesn't mean the branch still
  compiles, and a changelog line can land under a version that has already
  shipped.
- Agents open draft PRs. A person merges and releases.
- Rerun a failed check once. If it fails again, or fails on an unrelated PR,
  it's a bug on main and gets its own PR.

## Security problems

Don't open a public issue. Follow the private route in [SECURITY.md](../SECURITY.md).
