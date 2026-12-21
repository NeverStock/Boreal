#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# Run the real unprivileged installer in a temporary directory.
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
unset CDPATH
cd -P "$(dirname "$0")/.."
[[ $EUID != 0 && $# == 1 ]] || exit 64
src=$(cd -P "$1" && pwd)
tmp=$(mktemp -d /private/tmp/BorealTests.XXXXXXXX)
trap 'rm -rf -- "$tmp"' EXIT
dest="$tmp/Test Applications"
app="$dest/Boreal.app"
swiftc -D INSTALLER_FIXTURE -warnings-as-errors Installer/Monitor.swift -o "$tmp/test"
mustFail() {
    if "$@" >"$tmp/result" 2>&1; then echo "Unexpected success: $*" >&2; exit 1; fi
}
"$tmp/test" --prepare "$src" "$dest"
[[ ! -e "$dest" ]]
mustFail "$tmp/test" --bogus "$src" "$dest"
[[ ! -e "$dest" ]]
echo 'PASS: prepare and invalid actions do not install'
mkdir "$tmp/other"
ln -s "$tmp/other" "$dest"
mustFail "$tmp/test" --install "$src" "$dest"
unlink "$dest"
[[ -z $(ls -A "$tmp/other") ]]
mkdir "$dest"
ln -s "$tmp/other" "$app"
mustFail "$tmp/test" --install "$src" "$dest"
mustFail "$tmp/test" --update "$src" "$dest"
unlink "$app"
echo 'PASS: destination and bundle symlinks refused'
# Inject a post-placement verification failure in a disposable copy only.
sed 's/try require(try verify(target)==version,"Installed copy failed validation.")/try require(false,"Simulated late failure.")/' Installer/Monitor.swift >"$tmp/fault.swift"
swiftc -D INSTALLER_FIXTURE -warnings-as-errors "$tmp/fault.swift" -o "$tmp/fault"
mustFail "$tmp/fault" --install "$src" "$dest"
grep -q 'Simulated late failure' "$tmp/result"
[[ -z $(ls -A "$dest") ]]
echo 'PASS: failed first install leaves no installed or staged copy'
"$tmp/test" --install "$src" "$dest"
diff -rq "$src" "$app"
mustFail "$tmp/test" --install "$src" "$dest"
bad="$tmp/bad.app"
ditto --norsrc "$src" "$bad"
echo 'unexpected' >"$bad/Contents/X"
mustFail "$tmp/test" --update "$bad" "$dest"
unlink "$bad/Contents/X"
ln "$bad/Contents/Info.plist" "$tmp/hard"
mustFail "$tmp/test" --update "$bad" "$dest"
unlink "$tmp/hard"
printf '\nchanged\n' >>"$bad/Contents/Resources/LICENSE"
mustFail "$tmp/test" --update "$bad" "$dest"
diff -rq "$src" "$app"
echo 'PASS: existing install intact after extra file, hard link and damaged resource'
inode=$(stat -f %i "$app")
mustFail "$tmp/fault" --update "$src" "$dest"
grep -q 'Simulated late failure' "$tmp/result"
[[ $(stat -f %i "$app") == "$inode" && $(ls -A "$dest") == 'Boreal.app' ]]
diff -rq "$src" "$app"
echo 'PASS: late update failure restores original app without overwriting the backup'
"$tmp/test" --update "$src" "$dest"
[[ $(stat -f %i "$app") != "$inode" && $(stat -f %i "$dest/.Boreal.previous") == "$inode" ]]
mustFail "$tmp/test" --update "$src" "$dest"
"$tmp/test" --rollback "$src" "$dest"
[[ $(stat -f %i "$app") == "$inode" ]]
diff -rq "$src" "$app"
echo 'PASS: atomic update, previous copy protected and original inode restored'
"$tmp/test" --check-migration "$src" "$dest"
[[ -d "$app" ]]
"$tmp/test" --retire "$src" "$dest"
[[ ! -e "$app" && $(stat -f %i "$dest/.Boreal.before-control") == "$inode" ]]
"$tmp/test" --install "$src" "$dest"
mustFail "$tmp/test" --retire "$src" "$dest"
diff -rq "$src" "$app"
echo 'PASS: migration preserves original copy, refuses to overwrite a previous migration'
mustFail "$tmp/test" --remove "$src" "$tmp/other"
[[ -z $(ls -A "$tmp/other") ]]
echo 'PASS: remove refused for missing install'
