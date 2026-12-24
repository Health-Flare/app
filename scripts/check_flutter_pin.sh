#!/usr/bin/env bash
# Checks that every place pinning the Flutter SDK agrees:
#
#   1. FLUTTER_VERSION in every workflow under .github/workflows/
#   2. Renovate's `constraints.flutter` in renovate.json5
#
# Renovate regenerates pubspec.lock with the Flutter in (2). Without it,
# Renovate picks the newest Flutter allowed by the lock's `sdks:` range, so
# lock-file maintenance pulls in versions our pinned Flutter can't resolve
# (test_api past flutter_test's exact pin, packages needing a newer Dart),
# and `flutter pub get --enforce-lockfile` fails in the F-Droid build. When
# you bump FLUTTER_VERSION, bump the Renovate constraint in the same PR.
#
# Usage (repo root): scripts/check_flutter_pin.sh
set -euo pipefail

cd "$(dirname "$0")/.."

fail=0
err() { echo "::error::$*" >&2; fail=1; }

# Workflow pins: `FLUTTER_VERSION: "x.y.z"` or `FLUTTER_VERSION: 'x.y.z'`.
pins=$(grep -E '^[[:space:]]*FLUTTER_VERSION:' .github/workflows/*.y*ml \
  | sed -E "s/^([^:]+):[[:space:]]*FLUTTER_VERSION:[[:space:]]*['\"]?([^'\" ]+)['\"]?.*/\1 \2/" || true)
[[ -n "$pins" ]] || { err "No FLUTTER_VERSION found in .github/workflows/."; exit 1; }

want=$(echo "$pins" | awk 'NR==1 {print $2}')
while read -r file version; do
  [[ "$version" == "$want" ]] || err "$file pins Flutter $version, but other workflows pin $want."
done <<< "$pins"

# Renovate: first `flutter: '...'` inside the top-level `constraints:` block.
renovate=$(awk '/^  constraints:/ {f=1} f && /flutter:/ {gsub(/[^0-9.]/, "", $2); print $2; exit}' renovate.json5)
if [[ -z "$renovate" ]]; then
  err "renovate.json5 has no constraints.flutter. Add constraints: { flutter: '$want' }."
elif [[ "$renovate" != "$want" ]]; then
  err "renovate.json5 constraints.flutter is $renovate but the workflows pin $want. Set it to '$want'."
fi

[[ $fail -eq 0 ]] && echo "Flutter $want pinned consistently (workflows + Renovate)."
exit $fail
