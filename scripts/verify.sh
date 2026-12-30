#!/usr/bin/env bash
# The checks CI gates a merge on (.github/workflows/ci.yml), in one command.
#
#   bash scripts/verify.sh          # everything
#   bash scripts/verify.sh --quick  # all but the tests
#
# Golden images are only compared on Linux, where CI renders them.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

# Set when git runs this from a hook. In a worktree they make the flutter
# tool read this repo's git data as its own and report a bogus version.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE

step() { printf '\n== %s\n' "$1"; }

# First: without packages, dart format falls back to other defaults.
step "Packages"
flutter pub get >/dev/null
step "Offline scan"
bash scripts/check_urls.sh
step "Flutter version pin"
bash scripts/check_flutter_pin.sh
step "Formatting"
dart format --output=none --set-exit-if-changed lib/ test/
step "Analysis"
flutter analyze --fatal-infos

if [[ "${1:-}" != "--quick" ]]; then
  step "Tests"
  if [[ "$(uname -s)" == "Linux" ]]; then
    flutter test --reporter=failures-only
  else
    # shellcheck disable=SC2046 # one argument per path, none with spaces
    flutter test --reporter=failures-only \
      $(find test -mindepth 1 -maxdepth 1 ! -name 'golden*' \( -type d -o -name '*_test.dart' \))
  fi
fi

printf '\nAll checks passed.\n'
