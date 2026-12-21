#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# Local static checks and sanitizer tests. Never install or connect to a service.
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
unset CDPATH
cd -P "$(dirname "$0")/.."
[[ $EUID != 0 ]] || exit 1
q=$(mktemp -d /private/tmp/BorealChecks.XXXXXXXX)
trap 'rm -rf -- "$q"' EXIT
for file in *.sh ../make-installer.sh Installer/*.sh Tests/*.sh; do bash -n "$file"; done
plutil -lint Info.plist LaunchAgent.plist LaunchDaemon.plist Installer/Components.plist Installer/Info.plist
swiftc -typecheck -warnings-as-errors Installer/Monitor.swift
swiftc -swift-version 5 -typecheck -warnings-as-errors Languages.swift Installer/{Localization,Setup,Window,Main}.swift
echo "PASS: installer syntax, property lists and Swift type check"
for unit in SMC Board Link Survey Peer Limits CPUTrace -DCONTROLLER:SMC -DCONTROLLER:Board -DCONTROLLER:Control -DCONTROLLER:Peer; do
    args=()
    if [[ $unit == *:* ]]; then args+=("${unit%%:*}"); fi
    src=${unit##*:}.c
    echo "Analyze $unit"
    set +u
    clang --analyze -Xanalyzer -analyzer-output=text -std=c11 -Wall -Wextra -Werror "${args[@]}" "$src" >"$q/output" 2>&1 || { cat "$q/output"; exit 1; }
    set -u
    if [[ -s "$q/output" ]]; then cat "$q/output";exit 1;fi
done
echo 'PASS: clean Clang analyzer output for eleven compilation units'
flags=(-std=c11 -g -O1 -fno-omit-frame-pointer -fsanitize=address,undefined -fno-sanitize-recover=all -I. -framework IOKit -framework CoreFoundation)
for mode in client controller; do
    units=(Board.c Link.c)
    if [[ $mode == controller ]]; then units=(-DCONTROLLER); fi
    clang "${flags[@]}" Tests/Boundaries.c "${units[@]}" -o "$q/check"
    "$q/check"
done
clang "${flags[@]}" Tests/Power.c Board.c -o "$q/power"
"$q/power"
clang "${flags[@]}" Tests/Survey.c Survey.c -o "$q/survey"
"$q/survey"
clang "${flags[@]}" Tests/Limits.c -Wl,-weak-lIOReport -o "$q/limits"
"$q/limits"
clang "${flags[@]}" Tests/CPUTrace.c -Wl,-weak-lIOReport -o "$q/cputrace"
"$q/cputrace"
echo 'PASS: address and undefined behavior sanitizers on simulated sensor and permission tests'
