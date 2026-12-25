#!/bin/bash
# Build the universal, ad-hoc signed GitHub download without installing it.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
stage=$(mktemp -d "$PWD/.build/package.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT

BUILD_ONLY=1 bash install.sh "$stage"
app="$stage/IP Spec.app"
bin="$app/Contents/MacOS/IPSpec"
version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist")
case "$(uname -m)" in
    arm64) other=x86_64 ;;
    x86_64) other=arm64 ;;
    *) echo "Unsupported build host" >&2; exit 1 ;;
esac
xcrun swiftc -swift-version 6 -O -module-cache-path "$stage/modules" \
    -target "$other-apple-macos13.0" Sources/*.swift -o "$stage/other"
xcrun lipo -create "$bin" "$stage/other" -output "$stage/universal"
mv "$stage/universal" "$bin"
codesign --force --sign - "$app"

archive="IP-Spec-$version-macOS.zip"
ditto -c -k --norsrc --noextattr --noqtn --keepParent "$app" "$stage/$archive"
ditto -x -k "$stage/$archive" "$stage/verify"
unpacked="$stage/verify/IP Spec.app"
for arch in arm64 x86_64; do
    xcrun lipo "$unpacked/Contents/MacOS/IPSpec" -verify_arch "$arch"
done
codesign --verify --strict --all-architectures "$unpacked"
mv "$stage/$archive" .build/
(cd .build && shasum -a 256 "$archive" | tee "$archive.sha256")
