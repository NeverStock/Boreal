#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# Inspect a trusted build before installation. No registration or driver writes.
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
unset CDPATH
cd -P "$(dirname "$0")/.."
[[ $EUID != 0 ]] || exit 1
app=$(cd -P "${1:-build/Boreal.app}" && pwd)
[[ "$app" != /Applications/* && "$app" != "$HOME"/Applications/* ]] || exit 1
./install.sh --prepare "$app"
exe="$app/Contents/MacOS/Boreal"
[[ ! -e "$app/Contents/Helpers" && ! -e "$app/Contents/Library" ]]
[[ $(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist") == local.boreal.cooling ]]
echo "PASS: one app identity without helpers, daemons or system extensions"
panel="$app/Contents/MacOS/BorealPanel"
codesign --verify --strict --all-architectures '-R=identifier "local.boreal.panel"' "$panel"
for cpu in arm64 x86_64; do
    lipo "$panel" -verify_arch "$cpu"
    ui=$(nm -arch "$cpu" "$panel")
    if grep -Eq ' (_smc_open|_sample|_surveyOpen|_connect|_openSession|_releaseSession|_boostSession|_allowVerifiedService|_setFanTarget|_supervise|_worker)$' <<<"$ui"; then exit 1; fi
    echo "PASS: $cpu panel has no sensor or service client entry points"
    lipo "$exe" -verify_arch "$cpu"
    symbols=$(nm -arch "$cpu" "$exe")
    if grep -Eq ' (_setFanTarget|_giveBack|_supervise|_worker)$' <<<"$symbols"; then exit 1; fi
    if grep -Fq 'URLSession' <<<"$symbols"; then exit 1; fi
    echo "PASS: $cpu client contains no URLSession, fan write or supervisor functions"
done
[[ $("$exe" --service-status) == "fans=unavailable login=-1" ]]
if "$exe" --verify-service; then exit 1; fi
rc=0
"$exe" --preview --verify-service || rc=$?
[[ $rc == 64 ]]
echo "PASS: uninstalled copy denies service access and mixed maintenance arguments"
if [[ $(uname -m) == x86_64 ]]; then
    if "$exe" --check-hardware; then exit 1; fi
    echo "PASS: Intel process cannot enable control"
fi
rc=0
"$panel" --updates </dev/null || rc=$?
[[ $rc == 64 ]]
echo "PASS: update interface refuses an ordinary stdin without the private channel"
