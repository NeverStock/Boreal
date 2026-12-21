#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# Inspect a locally built pair of packages. Run the service-file transaction
# on a disposable tree with simulated ownership, no installer or launchd calls.
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
unset CDPATH
cd -P "$(dirname "$0")/.."
[[ $EUID != 0 ]] || exit 1
build=${1:-build}
tmp=$(mktemp -d /private/tmp/BorealPackages.XXXXXXXX)
trap 'rm -rf -- "$tmp"' EXIT
cp "$build/Boreal-Control.pkg" "$build/Boreal-Remove-Service.pkg" "$tmp/"
pkgutil --expand-full "$tmp/Boreal-Control.pkg" "$tmp/control"
pkgutil --expand-full "$tmp/Boreal-Remove-Service.pkg" "$tmp/remove"
grep -q 'install-location="/Applications"' "$tmp/control/PackageInfo"
grep -q 'relocatable="false"' "$tmp/control/PackageInfo"
payload="$tmp/control/Payload/Boreal.app"
codesign --verify --deep --strict "$payload"
[[ -f "$payload/Contents/Resources/LICENSE" ]]
# The bundle signature changes when helpers are attached. The UI machine code must not.
for arch in arm64 x86_64; do
    otool -arch "$arch" -s __TEXT __text "$build/Boreal.app/Contents/MacOS/Boreal" | tail -n +2 >"$tmp/original"
    otool -arch "$arch" -s __TEXT __text "$payload/Contents/MacOS/Boreal" | tail -n +2 >"$tmp/packaged"
    [[ -s "$tmp/original" ]]
    cmp "$tmp/original" "$tmp/packaged"
done
cmp "$build/Boreal.app/Contents/Info.plist" "$payload/Contents/Info.plist"
echo 'PASS: both package slices use the original universal app code and identity'
lsbom -p fug "$tmp/control/Bom" >"$tmp/bom"
awk '$2 != 0 || $3 != 0 || ($1 != "." && $1 !~ /^\.\/(\._)?Boreal\.app(\/|$)/) { exit 1 }' "$tmp/bom"
for script in "$tmp/control/Scripts/preinstall" "$tmp/control/Scripts/postinstall" "$tmp/remove/Scripts/postinstall"; do
    bash -n "$script"
    grep -Fxq 'owner=$(/usr/bin/stat -f %u /dev/console)' "$script"
    if grep -Eq '^owner=[0-9]+' "$script"; then exit 1; fi
done
echo 'PASS: nonrelocatable package, restricted payload, ownership, signatures, scripts'
digest=$(codesign -dv -vv --arch arm64 "$payload" 2>&1 | sed -n 's/^CDHash=//p')
hash=$(shasum -a 256 "$payload/Contents/Helpers/BorealControl")
helperSHA=${hash%% *}
grep -qx "digest=$digest" "$tmp/control/Scripts/postinstall"
grep -qx "helperSHA=$helperSHA" "$tmp/control/Scripts/postinstall"
grep -qx "digest=$digest" "$tmp/remove/Scripts/postinstall"
echo 'PASS: matching package pins'
# No production script receives a configurable destination. Adapt only the
# ownership checks and paths of test copies, executed without privileges.
mkdir -p "$tmp/lab/tools"
ditto --norsrc "$payload" "$tmp/lab/Boreal.app"
store="$tmp/lab/tools/local.boreal.cooling"
cat >"$tmp/lab.sh" <<'LAB'
set -euo pipefail
root=$1
phase=$2
fault=$3
source Installer/guards.sh
app="$root/Boreal.app"
tools="$root/tools"
store="$tools/local.boreal.cooling"
helper="$app/Contents/Helpers/BorealControl"
owner=$EUID
build=$(plutil -extract CFBundleVersion raw Info.plist)
environmentCheck() { [[ $EUID != 0 && $root == /private/tmp/BorealPackages.*/lab ]]; }
node() {
    [[ ! -L $1 && $(stat -f %u "$1") == "$EUID" && $(stat -f %Lp "$1") == "$3" ]] || fail 'test node'
    if [[ $2 == f ]]; then [[ -f $1 && $(stat -f %l "$1") == 1 ]] || fail "test file"; fi
}
checkBundle() { codesign --verify --deep --strict --all-architectures "$app"; codesign --verify --strict --architecture arm64 "-R=identifier \"local.boreal.cooling\" and cdhash H\"$1\"" "$app"; }
launchctl() { [[ "$fault" == active ]]; }
if [[ "$fault" == late ]]; then existingPair() { fail 'simulated final check failure'; }; fi
# Reproduce both phases without root. Other transaction tests focus on file recovery.
chown() { [[ $1 == root:wheel && $2 == "$tools"/.boreal-session.* ]]; }
if [[ $phase == session ]]; then
    saveSession
    if [[ $fault == switched ]]; then owner=$((owner+1)); fi
    if [[ $fault == changed ]]; then digest=wrong; fi
    consumeSession
    exit 0
fi
saveSession() { :; }
consumeSession() { :; }
source "$phase"
LAB
sed -e 's/-o root -g wheel //g' -e '/^chown root:wheel/d' Installer/commit.sh >"$tmp/commit"
clientSHA=$(shasum -a 256 "$payload/Contents/MacOS/Boreal")
clientSHA=${clientSHA%% *}
grep -qx "clientSHA=$clientSHA" "$tmp/control/Scripts/postinstall"
export digest helperSHA clientSHA
simulate() { /bin/bash "$tmp/lab.sh" "$tmp/lab" "$1" "$2"; }
reject() {
    # Use a separate shell so tests retain fail-fast behavior inside functions.
    if simulate "$1" "$2" >"$tmp/rejection" 2>&1; then echo "Unexpected acceptance of $2"; exit 1; fi
}
reject session switched
grep -q 'Active user or package changed' "$tmp/rejection"
reject session changed
grep -q 'Active user or package changed' "$tmp/rejection"
simulate session none
[[ -z $(ls -A "$tmp/lab/tools") ]]
echo 'PASS: target user resolved locally, account and package changes between phases refused'
clientSHA=bad reject "$tmp/commit" changed
grep -q 'Universal client checksum mismatch' "$tmp/rejection"
[[ ! -e "$store" ]]
echo 'PASS: complete universal executable digest checked before service replacement'
awk '/^stagedHash=/{print "echo changed >> \"$stage/new/BorealControl\""} {print}' "$tmp/commit" >"$tmp/damaged"
reject "$tmp/damaged" changed
grep -q 'Staged controller checksum mismatch' "$tmp/rejection"
[[ ! -e "$store" && -z $(ls -A "$tmp/lab/tools") ]]
echo 'PASS: changed staged worker rejected before service replacement'
reject "$tmp/commit" late
grep -q 'simulated final' "$tmp/rejection"
[[ ! -e "$store" ]]
echo 'PASS: failed initial service transaction removes staged service files'
chmod 755 "$tmp/lab/Boreal.app"
simulate Installer/preflight.sh none
echo 'PASS: same verified payload can resume after a missing initial pin'
simulate "$tmp/commit" none
simulate Installer/preflight.sh none
cp "$store/client" "$tmp/reference"
printf 'previous worker' >"$store/BorealControl"
reject "$tmp/commit" late
grep -q 'simulated final' "$tmp/rejection"
cmp "$tmp/reference" "$store/client"
printf '%s %040d\n' "$EUID" 1 >"$store/client"
simulate Installer/preflight.sh none
printf '%s %040d\n' 0 1 >"$store/client"
reject Installer/preflight.sh other
cp "$tmp/reference" "$store/client"
echo 'PASS: exact-payload repair accepts same user, rejects mismatched owner'
[[ $(cat "$store/BorealControl") == 'previous worker' ]]
echo 'PASS: failed service update restores the previous pair'
simulate "$tmp/commit" none
reject Installer/remove.sh active
[[ -f "$store/client" ]]
ln -s "$tmp/reference" "$store/extra"
reject Installer/remove.sh none
unlink "$store/extra"
simulate Installer/remove.sh none
[[ ! -e "$store" && -f "$tmp/reference" && -d "$payload" ]]
echo 'PASS: refuse active or unexpected state, remove only service pair'
