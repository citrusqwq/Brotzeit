#!/bin/bash
# Build the same data pack for all selected desktop runtimes.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
target=all
case "${1:-}" in
    --windows-only|--macos-only|--linux-only|--app-only) target=$1; shift ;;
    --*) echo "Unknown option: $1" >&2; exit 2 ;;
esac
src=$(cd "${1:-local/export}" && pwd)
godot=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
version=$(awk -F'"' '/^config\/version=/ {print $2; exit}' Spiel/project.godot)
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
templates=(NotoSansSC.ttf NotoSansSC-OFL.txt)
if [[ $target == all || $target == --windows-only ]]; then templates+=(windows_release_x86_64.exe); fi
if [[ $target == all || $target == --linux-only ]]; then templates+=(linux_release.x86_64); fi
if [[ $target == all || $target == --macos-only || $target == --app-only ]]; then templates+=(macos.zip); fi
for file in "${templates[@]}"; do
    if [[ ! -s "$src/$file" ]]; then echo "Missing $src/$file" >&2; exit 1; fi
done
mkdir -p build
stage=$(mktemp -d "$root/build/.pack.XXXXXX")
trap 'rm -rf "$stage"' EXIT
export COPYFILE_DISABLE=1
dest="$stage/Brotzeit"
mkdir "$dest"
"$godot" --headless --path "$root/Spiel" --script "$root/tools/desktop_pack.gd" -- "$dest" "$src"
install -m 644 "$src/NotoSansSC-OFL.txt" "$dest/"
package() {
    local archive="Brotzeit-$version-$1.zip"
    shift
    (cd "$stage" && zip -X -q -r "$archive" "$@" Brotzeit/{GODOT_LICENSES.txt,NotoSansSC-OFL.txt})
    unzip -tq "$stage/$archive"
    mv "$stage/$archive" "$root/build/$archive"
    echo "$root/build/$archive"
}
if [[ $target == all || $target == --windows-only ]]; then
    install -m 644 "$src/windows_release_x86_64.exe" "$dest/Brotzeit.exe"
    package Windows-x64 Brotzeit/Brotzeit.exe Brotzeit/Brotzeit.pck
fi
if [[ $target == all || $target == --linux-only ]]; then
    install -m 755 "$src/linux_release.x86_64" "$dest/Brotzeit.x86_64"
    package Linux-x64 Brotzeit/Brotzeit.x86_64 Brotzeit/Brotzeit.pck
fi
if [[ $target == all || $target == --macos-only || $target == --app-only ]]; then
    app="$dest/Brotzeit.app"
    contents="$app/Contents"
    mkdir -p "$contents/MacOS" "$contents/Resources"
    for arch in arm64 x86_64; do
        unzip -p "$src/macos.zip" "macos_template.app/Contents/MacOS/godot_macos_release.$arch" > "$stage/$arch"
    done
    lipo -create "$stage/arm64" "$stage/x86_64" -output "$contents/MacOS/Brotzeit"
    chmod 755 "$contents/MacOS/Brotzeit"
    unzip -p "$src/macos.zip" 'macos_template.app/Contents/Resources/PrivacyInfo.xcprivacy' > "$contents/Resources/PrivacyInfo.xcprivacy"
    sed "s/>VERSION</>$version</" macos/Info.plist > "$contents/Info.plist"
    plutil -lint "$contents/Info.plist"
    install -m 644 macos/Brotzeit.icns "$contents/Resources/"
    mv "$dest/Brotzeit.pck" "$contents/Resources/"
    codesign --force --sign - "$app"
    codesign --verify --strict --all-architectures "$app"
    if [[ $target == --app-only ]]; then
        if [[ -d "$root/Brotzeit.app" ]]; then mv "$root/Brotzeit.app" "$stage/previous.app"; fi
        if ! mv "$app" "$root/Brotzeit.app"; then
            if [[ -d "$stage/previous.app" ]]; then mv "$stage/previous.app" "$root/Brotzeit.app"; fi
            exit 1
        fi
        echo "Built $root/Brotzeit.app"
    else
        package macOS-Universal Brotzeit/Brotzeit.app
    fi
fi
