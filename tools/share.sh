#!/bin/bash
# Build the Windows and Linux x86-64 playtest ZIPs from local release templates.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
stage="$root/build/desktop"
templates=(windows_release_x86_64.exe NotoSansSC.ttf NotoSansSC-OFL.txt)
windows_only=false
if [[ ${1:-} == --windows-only ]]; then
    windows_only=true
    stage="$root/build/windows"
    shift
else
    templates+=(linux_release.x86_64)
fi
src=$(cd "${1:-local/export}" && pwd)
godot=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
version=$(awk '/CFBundleShortVersionString/{getline;gsub(/[^0-9.]/,"");print;exit}' macos/Info.plist)
test -n "$version"
for file in "${templates[@]}"; do
    if [[ ! -s "$src/$file" ]]; then echo "Missing $src/$file" >&2; exit 1; fi
done
dest="$stage/Brotzeit"
mkdir -p "$dest"
"$godot" --headless --path "$root/Spiel" --script "$root/tools/desktop_pack.gd" -- "$dest" "$src"
if ! "$windows_only"; then
    install -m 755 "$src/linux_release.x86_64" "$dest/Brotzeit.x86_64"
fi
install -m 644 "$src/windows_release_x86_64.exe" "$dest/Brotzeit.exe"
install -m 644 "$src/NotoSansSC-OFL.txt" "$dest/NotoSansSC-OFL.txt"
cd "$stage"
# Only package these files, even if the build folder contains earlier tests.
package_desktop() {
    local target=$1
    shift
    local archive="$root/build/Brotzeit-$version-$target-x64.zip"
    COPYFILE_DISABLE=1 zip -X -q -FS "$archive" "$@" Brotzeit/{Brotzeit.pck,GODOT_LICENSES.txt,NotoSansSC-OFL.txt}
    unzip -tq "$archive"
    echo "$archive"
}
package_desktop Windows Brotzeit/Brotzeit.exe
if ! "$windows_only"; then
    package_desktop Linux Brotzeit/Brotzeit.x86_64
    package_desktop Windows-Linux Brotzeit/Brotzeit.exe Brotzeit/Brotzeit.x86_64
fi
