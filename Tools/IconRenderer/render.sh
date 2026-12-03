#!/bin/zsh
# Regenerates Pomodoro/Assets.xcassets/AppIcon.appiconset/AppIcon.png from the shared tomato view.
# Optional first argument: path for a preview sheet PNG.
set -euo pipefail
ROOT="${0:A:h:h:h}"
BUILD="$(mktemp -d)"
swiftc -parse-as-library -O \
  "$ROOT/Shared/Theme.swift" \
  "$ROOT/Shared/TomatoShapes.swift" \
  "$ROOT/Shared/TomatoView.swift" \
  "$ROOT/Tools/IconRenderer/main.swift" \
  -o "$BUILD/icon-renderer"
"$BUILD/icon-renderer" "$ROOT/Pomodoro/Assets.xcassets/AppIcon.appiconset/AppIcon.png" ${1:+"$1"}
rm -rf "$BUILD"
