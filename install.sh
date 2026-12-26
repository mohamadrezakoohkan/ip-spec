#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
destination="${1:-$HOME/Applications}"
mkdir -p "$destination"
target="$destination/IP Spec.app"
if [[ -e "$target" ]]; then
    echo "IP Spec.app already exists in $destination. Quit and move it before reinstalling." >&2
    exit 1
fi
stage=$(mktemp -d "$destination/.ip-spec.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
app="$stage/IP Spec.app"
mkdir -p "$app/Contents/MacOS"
mkdir -p "$app/Contents/Resources"
cp Resources/IPSpec.icns "$app/Contents/Resources/"
cp Info.plist "$app/Contents/"
bin="$app/Contents/MacOS/IPSpec"
xcrun swiftc -swift-version 6 -O -module-cache-path "$stage/modules" \
    -target "$(uname -m)-apple-macos13.0" Sources/*.swift -o "$bin"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
xcrun swiftc -swift-version 6 -module-cache-path "$stage/modules" \
    Sources/{Country,Connection,IPDetails,Updates}.swift Tests/main.swift -o "$stage/tests"
"$stage/tests"
mv "$app" "$target"
if [[ "${BUILD_ONLY:-0}" != 1 ]]; then open "$target"; fi
