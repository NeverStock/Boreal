#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# Maintainers only. End users open Boreal Installer from the DMG.
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
unset CDPATH
umask 022
cd -P "$(dirname "$0")"
[[ $EUID != 0 && $# -le 1 ]] || exit 64
out=${1:-"$PWD/build"}
[[ ! -L "$out" ]] || exit 1
mkdir -p "$out"
out=$(cd -P "$out" && pwd)
cd Source
version=$(plutil -extract CFBundleShortVersionString raw Info.plist)
image="Boreal-$version.dmg"
[[ ! -e "$out/$image" && ! -L "$out/$image" ]] || { echo "Choose a fresh output folder."; exit 1; }
tmp=$(mktemp -d "$out/.BorealKit.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
mkdir "$tmp/disk"
./build.sh "$tmp/product"
./Installer/package.sh --stage "$tmp/product"
./Tests/Universal.sh "$tmp/product/Boreal.app"
./Tests/Installer.sh "$tmp/product/Boreal.app"
./Tests/Packages.sh "$tmp/product"
./Installer/assemble.sh "$tmp/product" "$tmp/disk"
./Tests/Distribution.sh "$tmp/disk/Boreal Installer.app"
./Tests/Setup.sh "$tmp/disk/Boreal Installer.app"
hdiutil create -srcfolder "$tmp/disk" -volname "Boreal $version" -fs HFS+ -format UDZO "$tmp/$image"
hdiutil verify "$tmp/$image"
mv "$tmp/$image" "$out/"
(cd "$out" && shasum -a 256 "$image" >"$image.sha256")
echo "$out/$image"
