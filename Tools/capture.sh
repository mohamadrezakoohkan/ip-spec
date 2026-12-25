#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
output="${1:-.build/captures}"
mkdir -p "$output"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT

# Use a separate entry point so captures never start monitoring or register login items.
xcrun swiftc -swift-version 6 -module-cache-path "$stage/modules" \
    -target "$(uname -m)-apple-macos13.0" Sources/{Country,Connection,IPDetails,Updates,Delegate,Menu}.swift Tools/main.swift \
    -o "$stage/capture"
"$stage/capture" "$output" -AppleLanguages '(en)' -AppleLocale en_US
