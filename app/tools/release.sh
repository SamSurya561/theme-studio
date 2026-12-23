#!/usr/bin/env bash
# Puts a new version of the plugin and of the app on GitHub. Phones with the
# app then offer it as an update.
# 1. Raise the version in pubspec.yaml and app/pubspec.yaml (the same one; in
#    the app the number after + must go up as well).
# 2. Write what is new at the top of CHANGELOG.md: "## 2.1.0", then "- " lines.
# 3. Commit and push. Then run: bash app/tools/release.sh
set -euo pipefail
cd "$(dirname "$0")/.."
repo=SamSurya561/theme-studio  # The same as updateRepo in lib/updater.dart
v=$(sed -n 's/^version: *\([0-9.]*\)+.*/\1/p' pubspec.yaml)
[ "$v" = "$(sed -n 's/^version: *\([0-9.]*\).*/\1/p' ../pubspec.yaml)" ] || { echo "The versions in pubspec.yaml and app/pubspec.yaml differ."; exit 1; }
[ -f android/key.properties ] || { echo "android/key.properties is missing. Without the same key, phones refuse the update."; exit 1; }
[ -z "$(git status --porcelain)" ] || { echo "Commit your changes first."; exit 1; }
git fetch -q origin && [ "$(git rev-parse HEAD)" = "$(git rev-parse origin/main)" ] || { echo "Push your commits first."; exit 1; }
if gh release view "v$v" --repo "$repo" >/dev/null 2>&1; then echo "Version $v is already out."; exit 1; fi
notes=$(awk -v v="## $v" '$0 == v {on = 1; next} /^## / {on = 0} on' ../CHANGELOG.md)
[ -n "$(echo "$notes" | tr -d '[:space:]')" ] || { echo "CHANGELOG.md says nothing about $v."; exit 1; }
flutter build apk --release --split-per-abi
out=build/app/outputs/flutter-apk
gh release create "v$v" "$out/app-arm64-v8a-release.apk" "$out/app-armeabi-v7a-release.apk" "$out/app-x86_64-release.apk" \
  --repo "$repo" --target "$(git rev-parse HEAD)" --title "Theme Studio $v" --notes "$notes"
echo "Version $v is out. Phones offer it the next time the app is opened."
