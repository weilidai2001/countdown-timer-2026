#!/bin/bash
# Builds "Countdown Timer.app" for Apple silicon and Intel, and zips it for download.
# Usage: mac/build.sh <output folder> [version]
set -euo pipefail

mkdir -p "$1"
out=$(cd "$1" && pwd)
version=${2:-1.0.0}
cd "$(dirname "$0")"

universal=(-c release --arch arm64 --arch x86_64 --product CountdownTimer)
swift build "${universal[@]}"

app="$out/Countdown Timer.app"
rm -rf "$app" "$out/CountdownTimer-mac.zip"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp "$(swift build "${universal[@]}" --show-bin-path)/CountdownTimer" "$app/Contents/MacOS/"
cp icon.icns "$app/Contents/Resources/"
sed "s/VERSION/$version/" Info.plist > "$app/Contents/Info.plist"

# "-" signs without a certificate. macOS calls a downloaded app with no signature at all "damaged".
codesign --force --sign - "$app"
codesign --verify --strict "$app"
ditto -c -k --keepParent "$app" "$out/CountdownTimer-mac.zip"
ls -l "$out"
