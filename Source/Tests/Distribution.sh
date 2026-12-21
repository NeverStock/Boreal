#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# Developer test of a completed installer. Does not open macOS Installer.
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
unset CDPATH
cd -P "$(dirname "$0")/.."
[[ $EUID != 0 && $# == 1 ]] || exit 64
app=$(cd -P "$1" && pwd)
q=$(mktemp -d /private/tmp/BorealDisk.XXXXXXXX)
trap 'rm -rf -- "$q"' EXIT
exe="$app/Contents/MacOS/Boreal Installer"
resources="$app/Contents/Resources"
codesign --verify --deep --strict --all-architectures "$app"
env DEVELOPER_DIR="$q/no-developer-tools" "$exe" --inspect
echo 'PASS: precompiled installer verifies and extracts an intact payload with no developer directory'
ditto -x -k "$resources/Boreal.zip" "$q/base"
pkgutil --expand-full "$resources/Control.pkg" "$q/control"
pkgutil --expand-full "$resources/Remove.pkg" "$q/remove"
for bin in "$exe" "$app/Contents/Helpers/BorealFiles" "$q/base/Boreal.app/Contents/MacOS/Boreal" "$q/control/Payload/Boreal.app/Contents/MacOS/Boreal" "$q/base/Boreal.app/Contents/MacOS/BorealPanel" "$q/control/Payload/Boreal.app/Contents/MacOS/BorealPanel"; do
    for arch in arm64 x86_64; do lipo "$bin" -verify_arch "$arch"; done
done
echo 'PASS: installer, file handler and both packaged copies of the GUI support arm64 and x86_64'
for bin in "$exe" "$app/Contents/Helpers/BorealFiles" "$q/base/Boreal.app/Contents/MacOS/Boreal" "$q/control/Payload/Boreal.app/Contents/MacOS/Boreal" "$q/base/Boreal.app/Contents/MacOS/BorealPanel" "$q/control/Payload/Boreal.app/Contents/MacOS/BorealPanel" "$q/control/Payload/Boreal.app/Contents/Helpers/"*; do
    otool -L "$bin" >"$q/libs"
    strings -a "$bin" >"$q/strings"
    if grep -Eq '^[[:space:]]+/(Users/|Library/Developer/|Applications/Xcode|opt/|usr/local/)' "$q/libs"; then exit 1; fi
    if grep -Eq '/Users/|/var/folders/|/usr/bin/(swift|clang|xcrun|pkgbuild|xcodebuild)' "$q/strings"; then exit 1; fi
done
[[ -z $(find "$app" "$q/base" "$q/control/Payload" \( -name '*.command' -o -name '*.swift' -o -name '*.c' -o -name '*.h' \) -print) ]]
echo 'PASS: no source compilation payload, local build paths or developer-linked binaries'
for file in "$resources/"*.sh "$q/control/Scripts/"*install "$q/remove/Scripts/"*install; do
    bash -n "$file"
    if grep -Eq 'swiftc?|clang|xcodebuild|xcrun|pkgbuild|productbuild|/Users/|Install.command|sudo|osascript' "$file"; then exit 1; fi
done
echo 'PASS: installed scripts require no compilers, packaging tools or elevated shell prompt'
ditto --norsrc "$app" "$q/test.app"
printf 'changed' >> "$q/test.app/Contents/Resources/Boreal.zip"
if "$q/test.app/Contents/MacOS/Boreal Installer" --inspect >/dev/null 2>&1; then exit 1; fi
echo 'PASS: modified embedded archive rejected before installation'
