#!/bin/bash
# Build the Windows and Linux x86-64 playtest ZIPs from local release templates.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
src=$(cd "${1:-local/export}" && pwd)
godot=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
version=$(awk '/CFBundleShortVersionString/{getline;gsub(/[^0-9.]/,"");print;exit}' macos/Info.plist)
test -n "$version"
for file in linux_release.x86_64 windows_release_x86_64.exe NotoSansSC.ttf NotoSansSC-OFL.txt; do
    if [[ ! -s "$src/$file" ]]; then echo "Missing $src/$file" >&2; exit 1; fi
done
mkdir -p build/desktop/Brotzeit
dest="$root/build/desktop/Brotzeit"
"$godot" --headless --path "$root/Spiel" --script "$root/tools/desktop_pack.gd" -- "$dest" "$src"
install -m 755 "$src/linux_release.x86_64" "$dest/Brotzeit.x86_64"
install -m 644 "$src/windows_release_x86_64.exe" "$dest/Brotzeit.exe"
install -m 644 "$src/NotoSansSC-OFL.txt" "$dest/NotoSansSC-OFL.txt"
cd "$root/build/desktop"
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
package_desktop Linux Brotzeit/Brotzeit.x86_64
package_desktop Windows-Linux Brotzeit/Brotzeit.exe Brotzeit/Brotzeit.x86_64
