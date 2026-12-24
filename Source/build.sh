#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
unset CDPATH
cd -P "$(dirname "$0")"
umask 022
[[ $EUID != 0 ]] || { echo "Build as a regular user." >&2; exit 1; }
[[ $# -le 1 && ${1:-} != -* ]] || { echo "Usage: ./build.sh [output-dir]" >&2; exit 64; }
out=${1:-"$PWD/build"}
mkdir -p "$out"
out=$(cd -P "$out" && pwd)
tmp=$(mktemp -d "$out/.boreal-build.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
name=Boreal
target="$out/$name.app"
[[ ! -e "$target" && ! -L "$target" ]] || { echo "Output exists. Choose a new build directory." >&2; exit 1; }
bundle="$tmp/$name.app"
contents="$bundle/Contents"
mkdir -p "$contents"/{MacOS,Resources} "$tmp/Boreal.iconset"
cp -X Info.plist "$contents"
cp -X ../LICENSE "$contents/Resources/LICENSE"
swift Icon.swift "$tmp/Boreal.iconset"
iconutil -c icns "$tmp/Boreal.iconset" -o "$contents/Resources/Boreal.icns"
swiftOptions=(-swift-version 5 -O -whole-module-optimization)
files=(SMC Survey Board Link Limits CPUTrace)
archs=(arm64 x86_64)
for arch in "${archs[@]}"; do
    triple="$arch-apple-macos13.0"
    mkdir "$tmp/$arch"
    for f in "${files[@]}"; do
        clang -target "$triple" -std=c11 -O2 -Wall -Wextra -Werror -c "$f.c" -o "$tmp/$arch/$f.o"
    done
    shared=(Policy.swift Languages.swift Translation.swift DisplayState.swift Portable.swift Throttling.swift MacCaption.swift FanRotor.swift Chart.swift Controls.swift CurveEditor.swift Panel.swift UpdateLabels.swift Preferences.swift WindowLink.swift UpdateSchedule.swift main.swift)
    swiftc -target "$triple" "${swiftOptions[@]}" -D BOREAL_PANEL -import-objc-header Link.h "${shared[@]}" PanelModel.swift Release.swift ReleaseNetwork.swift UpdateImage.swift UpdateWindow.swift -framework IOKit -framework QuartzCore -framework AppKit -o "$tmp/panel-$arch"
    swiftc -target "$triple" "${swiftOptions[@]}" -import-objc-header Link.h "${shared[@]}" Engine.swift Login.swift Monitor.swift MenuBar.swift PanelHost.swift "$tmp/$arch"/*.o -Xlinker -weak-lIOReport -framework IOKit -framework QuartzCore -framework AppKit -o "$tmp/gui-$arch"
done
lipo -create "$tmp"/panel-* -output "$contents/MacOS/BorealPanel"
codesign --force --sign - --options runtime --identifier local.boreal.panel "$contents/MacOS/BorealPanel"
lipo -create "$tmp"/gui-* -output "$contents/MacOS/$name"
find "$contents" -type f ! -path '*/MacOS/*' ! -path '*/Helpers/*' -exec chmod 644 {} +
codesign --force --sign - --options runtime "$bundle"
codesign --verify --deep --strict --all-architectures "$bundle"
for cpu in arm64 x86_64; do lipo "$contents/MacOS/Boreal" -verify_arch "$cpu"; done
mv "$bundle" "$target"
echo "$target"
