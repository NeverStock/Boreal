#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# Developer build step. All compilation and package generation precede delivery.
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
unset CDPATH
umask 022
cd -P "$(dirname "$0")/.."
[[ $EUID != 0 && $# == 2 ]] || exit 64
build=$(cd -P "$1" && pwd)
dest=$(cd -P "$2" && pwd)
tmp=$(mktemp -d "$dest/.assembling.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
app="$tmp/Boreal Installer.app"
gui="$build/Boreal.app"
contents="$app/Contents"
resources="$contents/Resources"
[[ ! -e "$dest/Boreal Installer.app" && ! -L "$dest/Boreal Installer.app" ]] || exit 1
./install.sh --prepare "$gui"
plutil -lint Installer/Info.plist
for key in CFBundleShortVersionString CFBundleVersion; do
    [[ $(plutil -extract "$key" raw "$gui/Contents/Info.plist") == "$(plutil -extract "$key" raw Installer/Info.plist)" ]] || exit 1
done
mkdir -p "$contents"/{MacOS,Resources,Helpers}
cp -X Installer/Info.plist "$contents/"
cp -X "$gui/Contents/Resources/"{Boreal.icns,LICENSE} "$resources/"
cp -X "$build/Boreal-Control.pkg" "$resources/Control.pkg"
cp -X "$build/Boreal-Remove-Service.pkg" "$resources/Remove.pkg"
cp -X Installer/{guards,activate}.sh "$resources/"
chmod 644 "$resources"/*
for language in Installer/Localizations/*.lproj; do
    name=$(basename "$language")
    mkdir "$resources/$name"
    plutil -lint "$language/Installer.strings"
    plutil -convert binary1 -o "$resources/$name/Installer.strings" "$language/Installer.strings"
done
ditto -c -k --norsrc --noextattr --keepParent "$gui" "$resources/Boreal.zip"
pkgutil --expand-full "$resources/Control.pkg" "$tmp/pkg"
system="$tmp/pkg/Payload/Boreal.app"
codesign --verify --deep --strict --all-architectures "$system"
digest=$(codesign -dv -vv --arch arm64 "$system" 2>&1 | sed -n 's/^CDHash=//p')
[[ $digest =~ ^[0-9a-f]{40}$ ]] || exit 1
swiftc -swift-version 5 -warnings-as-errors Languages.swift Installer/{Localization,Setup,Window}.swift \
    Tests/InstallerLanguages.swift -o "$tmp/languages"
"$tmp/languages" "$resources" "$gui/Contents/Info.plist"
for cpu in arm64 x86_64; do
    flags=(-swift-version 5 -target "$cpu-apple-macos13.0" -O -whole-module-optimization -warnings-as-errors)
    swiftc "${flags[@]}" Installer/Monitor.swift -o "$tmp/files-$cpu"
    swiftc "${flags[@]}" Languages.swift Installer/{Localization,Setup,Window,Main}.swift -o "$tmp/setup-$cpu"
done
files="$contents/Helpers/BorealFiles"
lipo -create "$tmp"/files-* -output "$files"
lipo -create "$tmp"/setup-* -output "$contents/MacOS/Boreal Installer"
codesign --force --options runtime --identifier local.boreal.installer.files --sign - "$files"
hashLine() {
    local hash
    hash=$(shasum -a 256 "$2")
    printf '<key>%s</key><string>%s</string>\n' "$1" "${hash%% *}"
}
{
    echo '<plist version="1.0"><dict>'
    hashLine Files "$files"
    hashLine GUI "$gui/Contents/MacOS/Boreal"
    hashLine Panel "$gui/Contents/MacOS/BorealPanel"
    hashLine SystemGUI "$system/Contents/MacOS/Boreal"
    hashLine Worker "$system/Contents/Helpers/BorealControl"
    printf '<key>Digest</key><string>%s</string>\n' "$digest"
    for name in Boreal.zip Control.pkg Remove.pkg guards.sh activate.sh; do
        hashLine "$name" "$resources/$name"
    done
    echo '</dict></plist>'
} >"$resources/Payload.plist"
plutil -lint "$resources/Payload.plist"
codesign --force --options runtime --sign - "$app"
codesign --verify --deep --strict --all-architectures "$app"
"$contents/MacOS/Boreal Installer" --inspect
mv "$app" "$dest/"
