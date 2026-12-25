#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
destination="${1:-$HOME/Applications}"
mkdir -p "$destination"
target="$destination/IP Country.app"
if [[ -e "$target" ]]; then
    echo "IP Country.app already exists in $destination. Quit and move it before reinstalling." >&2
    exit 1
fi
stage=$(mktemp -d "$destination/.ip-country.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
app="$stage/IP Country.app"
mkdir -p "$app/Contents/MacOS"
cp Info.plist "$app/Contents/"
bin="$app/Contents/MacOS/IPCountry"
xcrun swiftc -swift-version 6 -O -module-cache-path "$stage/modules" \
    -target "$(uname -m)-apple-macos13.0" Sources/main.swift -o "$bin"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
"$bin" --test
mv "$app" "$target"
if [[ "${BUILD_ONLY:-0}" != 1 ]]; then open "$target"; fi
