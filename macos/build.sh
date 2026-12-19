#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p local
stage="$(mktemp -d "$PWD/local/mac.XXXXXX")"
app="$stage/Brotzeit.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources/Spiel"
cp macos/Info.plist "$app/Contents/"
cp macos/Brotzeit.icns "$app/Contents/Resources/"
clang -fobjc-arc -framework Cocoa macos/launcher.m -o "$app/Contents/MacOS/Brotzeit"
rsync -a --exclude=.godot --exclude='*.import' --exclude=.DS_Store Spiel/ "$app/Contents/Resources/Spiel/"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
if [[ -e Brotzeit.app ]]; then mv Brotzeit.app "$stage/previous.app"; fi
mv "$app" Brotzeit.app
echo "Built $PWD/Brotzeit.app"
