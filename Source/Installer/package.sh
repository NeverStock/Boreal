#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
unset CDPATH
umask 022
cd -P "$(dirname "$0")/.."
[[ $EUID != 0 && "$EUID" == "$(stat -f %u /dev/console)" ]] || { echo "Build as the logged-in user." >&2; exit 1; }
# Building the distribution never activates a service. Eligibility is checked
# on the receiving Mac by the GUI, both package phases and the service.
if [[ ${1:-} == --remove-only ]]; then
    [[ $(sysctl -n hw.model) == Mac17,9 && $(uname -m) == arm64 ]] || exit 1
fi
out=${2:-"$PWD/build"}
[[ $# -le 2 && $out == /* && ! -L "$out" ]] || exit 1
mkdir -p "$out"
for package in "$out/Boreal-Control.pkg" "$out/Boreal-Remove-Service.pkg"; do
    [[ ! -L "$package" && ! -d "$package" ]] || exit 1
done
tmp=$(mktemp -d /private/tmp/BorealPkg.XXXXXXXX)
trap 'rm -rf -- "$tmp"' EXIT
mkdir "$tmp/scripts" "$tmp/remove"
case "${1:-}" in
    --stage)
        # Attach the privileged components to a COPY of the universal app.
        # Only these two helper executables are compiled during provisioning.
        base="$out/Boreal.app"
        ./install.sh --prepare "$base"
        mkdir -p "$tmp/tree/Applications"
        app="$tmp/tree/Applications/Boreal.app"
        ditto --norsrc --noextattr "$base" "$app"
        contents="$app/Contents"
        mkdir -p "$contents/Helpers" "$contents/Library/LaunchAgents" "$contents/Library/LaunchDaemons"
        plutil -lint LaunchAgent.plist LaunchDaemon.plist
        cp -X LaunchAgent.plist "$contents/Library/LaunchAgents/local.boreal.cooling.start.plist"
        cp -X LaunchDaemon.plist "$contents/Library/LaunchDaemons/local.boreal.cooling.fans.plist"
        # LoginItem selects this agent only on macOS 27.2+. Preserve the
        # original launcher's deployment target across in-place upgrades.
        # Older build SDKs can still build the client and test the installer.
        loginTarget=15.0
        sdkVersion=$(xcrun --sdk macosx --show-sdk-version)
        if [[ $sdkVersion =~ ^([0-9]+)\.([0-9]+) ]] &&
           (( BASH_REMATCH[1] > 27 || (BASH_REMATCH[1] == 27 && BASH_REMATCH[2] >= 2) )); then
            loginTarget=27.2
        fi
        swiftc -target "arm64-apple-macos$loginTarget" -swift-version 5 -O Start.swift -framework AppKit -o "$contents/Helpers/BorealStart"
        codesign --force --sign - --options runtime --identifier local.boreal.cooling.start "$contents/Helpers/BorealStart"
        helper="$contents/Helpers/BorealControl"
        clang -target arm64-apple-macos15.0 -std=c11 -O2 -Wall -Wextra -Werror -DCONTROLLER SMC.c Board.c Control.c Peer.c -framework Security -framework IOKit -framework CoreFoundation -o "$helper"
        codesign --force --sign - --options runtime --identifier local.boreal.helper "$helper"
        codesign --force --sign - --options runtime "$app"
        ;;
    --remove-only)
        app=/Applications/Boreal.app
        [[ -d "$app" && ! -L "$app" && "$(stat -f %u "$app")" == 0 ]] || exit 1 ;;
    *) exit 64 ;;
esac
codesign --verify --deep --strict --all-architectures '-R=identifier "local.boreal.cooling"' "$app"
digest=$(codesign -dv -vv --arch arm64 "$app" 2>&1 | sed -n 's/^CDHash=//p')
clientSHA=$(shasum -a 256 "$app/Contents/MacOS/Boreal")
clientSHA=${clientSHA%% *}
hash=$(shasum -a 256 "$app/Contents/Helpers/BorealControl")
hash=${hash%% *}
build=$(plutil -extract CFBundleVersion raw "$app/Contents/Info.plist")
[[ $digest =~ ^[0-9a-f]{40}$ && $clientSHA =~ ^[0-9a-f]{64}$ && $hash =~ ^[0-9a-f]{64}$ && $build =~ ^[1-9][0-9]*$ ]] || exit 1
makePhase() {
    local phase=$1 dest=$2
    {
        echo '#!/bin/bash'
        echo 'set -euo pipefail'
        echo 'owner=$(/usr/bin/stat -f %u /dev/console)'
        printf 'digest=%s\nhelperSHA=%s\nclientSHA=%s\nbuild=%s\n' "$digest" "$hash" "$clientSHA" "$build"
        cat Installer/guards.sh "Installer/$phase.sh"
    } >"$dest"
    bash -n "$dest"
    chmod 755 "$dest"
}
if [[ $1 == --stage ]]; then
    makePhase preflight "$tmp/scripts/preinstall"
    makePhase commit "$tmp/scripts/postinstall"
    pkgbuild --root "$tmp/tree/Applications" --component-plist Installer/Components.plist \
        --scripts "$tmp/scripts" --identifier local.boreal.cooling.install --version "$build" \
        --ownership recommended --install-location /Applications "$tmp/Boreal-Control.pkg"
    mv -f "$tmp/Boreal-Control.pkg" "$out/Boreal-Control.pkg"
fi
makePhase remove "$tmp/remove/postinstall"
pkgbuild --nopayload --scripts "$tmp/remove" --identifier local.boreal.cooling.remove \
    --version "$build" "$tmp/Boreal-Remove-Service.pkg"
mv -f "$tmp/Boreal-Remove-Service.pkg" "$out/Boreal-Remove-Service.pkg"
echo "Staged optional packages. The target console account is checked at installation."
echo "Output: $out"
