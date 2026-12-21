#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# Compile a test-only copy of the installer engine. All file mutations are
# restricted to a disposable directory. Never invoke the system package.
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
unset CDPATH
cd -P "$(dirname "$0")/.."
[[ $EUID != 0 && $# == 1 ]] || exit 64
q=$(mktemp -d /private/tmp/BorealTests.XXXXXXXX)
trap 'rm -rf -- "$q"' EXIT
app="$q/Setup.app"
ditto --norsrc "$1" "$app"
base="$app/Contents"
sed -e 's@^    static let folder=.*@    static let folder=Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent("Test Applications")@' \
    -e 's@^    static let system=.*@    static let system=folder.appendingPathComponent("fixture-only")@' \
    -e 's@"Boreal|BorealPanel|BorealControl"@"unrelatedTestStub"@' \
    -e 's@^    private func package(_ name:String) throws {@    private func package(_ name:String) throws { fatalError("No system operations in tests") }\n    private func unusedPackage(_ name:String) throws {@' \
    Installer/Setup.swift >"$q/Engine.swift"
grep -q 'No system operations in tests' "$q/Engine.swift"
swiftc -swift-version 5 -warnings-as-errors "$q/Engine.swift" Tests/Setup.swift -o "$base/MacOS/Boreal Installer"
files="$base/Helpers/BorealFiles"
swiftc -D INSTALLER_FIXTURE -warnings-as-errors Installer/Monitor.swift -o "$files"
codesign --force --options runtime -s - --identifier local.boreal.installer.files "$files"
hash=$(shasum -a 256 "$files")
plutil -replace Files -string "${hash%% *}" "$base/Resources/Payload.plist"
codesign --force --options runtime -s - "$app"
env DEVELOPER_DIR="$q/disabled" "$base/MacOS/Boreal Installer"
