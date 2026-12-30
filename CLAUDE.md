# Claude Code Project Guide: Health Flare

Health Flare is a chronic illness tracking companion app for iOS and Android. It's built with Flutter, uses Riverpod for state management, Isar Community for local storage, and follows a feature-first architecture. The app is **offline-first**: no accounts, no cloud sync, no server of ours. The database is included in the OS's own backup (iCloud/Google), which is deliberate (see #97, #98). The one network exception is opt-in weather capture, which sends an approximate location (rounded to ~1 km) to the Open-Meteo API to fetch conditions at the time of a log entry (the location is never stored; only the resulting weather summary is saved). Privacy copy must never say data "never leaves the device": `test/unit/privacy_claims_test.dart` enforces this.

> **Read [docs/working-here.md](docs/working-here.md) first.** It has the rules for specs, tests, people's data and pull requests. This file covers architecture and code patterns.

## Quick Start Commands

```bash
# Run the app
flutter run

# Run all tests
flutter test

# Run specific test file
flutter test test/widget_test.dart

# Analyze code (must pass with zero issues)
flutter analyze

# Format code
dart format .

# Generate Riverpod code
dart run build_runner build --delete-conflicting-outputs

# Generate Isar code (separate project due to analyzer conflict)
./scripts/generate_isar.sh
```

## Pre-commit Hooks

Run once per clone to install the repo-tracked git hooks:

```bash
bash scripts/setup_hooks.sh
```

This points `core.hooksPath` at `.githooks/`, whose `pre-commit` hook mirrors
the CI gates in `.github/workflows/ci.yml` before a commit lands:

1. Formats staged Dart files (`dart format`) and re-stages them
2. Offline integrity scan (`scripts/check_urls.sh`)
3. Static analysis (`flutter analyze --fatal-infos`)
4. Tests (`flutter test`, excluding `test/golden`: golden-file pixel diffs
   are rendered on `ubuntu-latest` and commonly differ on macOS/Windows; CI
   still gates them on Linux)

Skip it for a single commit with `git commit --no-verify` if needed.

## Git & Pull Requests

This project is hosted on **GitHub**. Use the `gh` CLI for all repository operations:

### Branch Naming

Name branches by the kind of work, not by tool/author:

- `fix/<short-description>`: bug fixes
- `feature/<short-description>`: new features / enhancements

Do **not** prefix branches with `claude/` (or similar tool-identifying prefixes)
even when a session auto-generates one: rename to `fix/…` or `feature/…` before
pushing.

### Linking Starter-Work Branches to Issues

When a branch exists with starter work for an issue (e.g. specs added, a fix
partially scoped) before a PR is opened, make that discoverable on the issue
itself so anyone (human or AI agent) can pick up from it instead of
starting fresh:

1. Apply the `has-branch` label to the issue.
2. Add/update a `## Branch` section at the top of the issue body linking to
   the branch (e.g. `https://github.com/<owner>/<repo>/tree/<branch>`) and
   naming what's already there (specs, partial implementation, etc.).

Once a PR is opened, GitHub's own "Development" linking on the PR (via
`Closes #<issue>`) takes over: the manual `## Branch` note is only needed
for the pre-PR gap.

```bash
# Create a pull request (from current branch into main)
gh pr create --title "feat(foo): short title" --body "## Summary\n..."

# List open PRs
gh pr list

# Merge a PR
gh pr merge <number>

# View PR status / checks
gh pr view <number>
```

### Changelog

A PR with a user-visible change adds one file under `changes/`, named
`<issue>-<slug>.<section>.md` (see `changes/README.md`). Do **not** edit
`CHANGELOG.md` in a feature PR: every PR adding to the same Unreleased list
conflicted with every other open PR after each merge. Fragments are rolled
up at release time with `dart run tool/rollup_changes.dart --write`.

## Project Architecture

```
lib/
├── core/
│   ├── providers/      # Riverpod providers (state management)
│   ├── router/         # go_router configuration
│   └── theme/          # Colors, typography, theming
├── data/
│   ├── database/       # Isar database setup, migrations
│   └── models/         # Isar collection classes (*_isar.dart)
├── features/           # Feature-first organization
│   ├── dashboard/
│   ├── illness/
│   ├── journal/
│   ├── onboarding/
│   ├── profiles/
│   └── shell/
└── models/             # Domain models (immutable, non-Isar)

docs/features/          # BDD feature files (Gherkin scenarios)
test/                   # Unit and widget tests
integration_test/       # E2E tests
```

## Development Workflow

### Feature File → Test → Code → Validation

This project follows BDD-style development. The workflow is:

1. **Specify behavior** in `docs/features/*.feature` (Gherkin format)
2. **Write failing tests** that implement the scenarios, but only for scenarios not tagged `@unverified` (`bash scripts/unverified_specs.sh`)
3. **Implement the feature** in `lib/`
4. **Validate** by running tests and ensuring they pass

### Feature Files

Feature files are the source of truth for app behavior. Always check relevant `.feature` files before implementing. Key files:

| Feature | File |
|---------|------|
| Onboarding | `docs/features/onboarding.feature` |
| Illness tracking | `docs/features/illness.feature` |
| Journal entries | `docs/features/journal.feature` |
| Profiles | `docs/features/profiles.feature` |
| Navigation | `docs/features/navigation.feature` |
| Developer experience | `docs/features/developer-experience.feature` |

## Code Patterns

### Domain Models vs Isar Collections

- Domain models in `lib/models/` are immutable and used in business logic
- Isar collections in `lib/data/models/` handle persistence
- Providers convert between the two

Example:
```dart
// Domain model (lib/models/profile.dart)
class Profile {
  final String id;
  final String name;
  // ...
}

// Isar collection (lib/data/models/profile_isar.dart)
@collection
class ProfileIsar {
  Id? isarId;
  @Index(unique: true)
  late String id;
  late String name;
  // ...
}
```

### Riverpod Providers

Use `@riverpod` annotation for code generation:

```dart
@riverpod
class ProfileNotifier extends _$ProfileNotifier {
  @override
  Future<List<Profile>> build() async {
    // Load from Isar
  }
}
```

### Isar Code Generation

Isar generator conflicts with Riverpod generator. Use the isolated project:

```bash
# Edit schema in scripts/isar_codegen/lib/
# Then regenerate:
./scripts/generate_isar.sh

# Copy generated files to lib/data/models/
```

## Testing

### Test Structure

```
test/
├── unit/providers/     # Provider unit tests
├── widget/             # Widget tests
├── bdd/                # BDD step definitions
├── helpers/            # Test utilities (TestDatabase, TestAppBuilder)
└── fixtures/           # Test data factories
```

### Writing Tests

```dart
testWidgets('shows onboarding when no profile exists', (tester) async {
  await TestDatabase.initializeIsar();
  final isar = await TestDatabase.open();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [isarProvider.overrideWithValue(isar)],
      child: const HealthFlareApp(),
    ),
  );
  await tester.pump(const Duration(milliseconds: 500));

  expect(find.text('Your health story,\nin your hands.'), findsOneWidget);
});
```

### Running Tests

```bash
# All tests
flutter test

# With coverage
flutter test --coverage

# Specific test
flutter test test/widget/onboarding_screen_test.dart
```

## Code Quality Rules

### Must Pass

1. `flutter analyze`: zero warnings/errors
2. `dart format --set-exit-if-changed .`: code is formatted
3. No network URLs in Dart files (offline-first app): **exceptions (see `.url-scan-ignore`):** `healthflare.org` links (first-party domain, opened by the OS browser on explicit user tap, never called by app code) and `api.open-meteo.com` (the opt-in weather capture call: no API key or personal data sent). Add any new URL exception to `.url-scan-ignore` with a justification comment.
4. No `google_fonts` package (fonts are bundled locally)

### Conventions

- Use `package:health_flare/` imports, not relative imports
- Single quotes for strings
- Trailing commas for better diffs
- Cancel subscriptions and close sinks

## Common Tasks

### Adding a New Feature

1. Check/create scenarios in `docs/features/<feature>.feature`
2. Create screen in `lib/features/<feature>/screens/`
3. Create widgets in `lib/features/<feature>/widgets/`
4. Add provider in `lib/core/providers/<feature>_provider.dart`
5. Add route in `lib/core/router/app_router.dart`
6. Write tests in `test/widget/<feature>_test.dart`

### Adding a New Isar Collection

1. Create domain model in `lib/models/<name>.dart`
2. Create Isar model in `scripts/isar_codegen/lib/<name>_isar.dart`
3. Run `./scripts/generate_isar.sh`
4. Copy generated files to `lib/data/models/`
5. Register collection in `lib/data/database/app_database.dart`
6. Add migration if needed in `lib/data/database/migration_runner.dart`

### Adding a New Provider

1. Create file `lib/core/providers/<name>_provider.dart`
2. Use `@riverpod` annotation
3. Run `dart run build_runner build --delete-conflicting-outputs`
4. Commit the generated `.g.dart` file

## Key Design Decisions

### Offline-First

- No accounts, no cloud sync
- No analytics or telemetry
- All data stored in Isar on device
- Export/share only when user explicitly requests
- One narrow exception: opt-in weather capture calls the Open-Meteo API (coordinates sent,
  never stored; see the README's Privacy section, `docs/development.md`'s Offline-first rule, and `.url-scan-ignore`)

### Multi-Profile Support

- App supports multiple profiles (e.g., tracking for self and family)
- One profile is "active" at a time
- Profile switcher available from dashboard

### Privacy-Centric

- No login/account required
- No cloud sync
- Clear, specific privacy statements (no vague "we value privacy")

## Troubleshooting

### Isar "Failed to load dynamic library"

Call `initializeIsarCoreForTests()` (`test/helpers/isar_core.dart`) in `setUpAll`. Don't call `Isar.initializeIsarCore(download: true)` yourself: parallel test files load a half-written library and fail at random.

### Riverpod Generator Conflicts

Don't add `isar_community_generator` to main pubspec.yaml. Use the isolated `scripts/isar_codegen/` project.

### Tests Timing Out with pumpAndSettle

Use `pump(Duration(milliseconds: 500))` instead of `pumpAndSettle()` when providers are loading asynchronously.
