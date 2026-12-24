#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
unset CDPATH
[[ $EUID != 0 ]] || exit 1
cd "$(dirname "$0")"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/BorealTests.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
clang -I. -Wall -Wextra -Werror Tests/Power.c Board.c -framework IOKit -framework CoreFoundation -o "$tmp/power"
"$tmp/power"
swiftc -swift-version 5 -warnings-as-errors Release.swift ReleaseNetwork.swift UpdateImage.swift Tests/Releases.swift -o "$tmp/releases"
"$tmp/releases"
swiftc Policy.swift Tests/PolicyTests.swift -o "$tmp/policy"
"$tmp/policy"
swiftc Policy.swift Tests/Stability.swift -o "$tmp/stability"
"$tmp/stability"
swiftc Policy.swift Tests/Handoff.swift -o "$tmp/handoff"
"$tmp/handoff"
clang -Wall -Wextra -Werror -I. -DCONTROLLER -Dcompatible=physicalProfile \
    -DclamshellClosed=physicalClamshellClosed -c Board.c -o "$tmp/mockBoard.o"
clang -Wall -Wextra -Werror -I. -DMOCK -DCONTROLLER Tests/FakeDevice.c "$tmp/mockBoard.o" Control.c -framework IOKit -framework CoreFoundation -o "$tmp/mock"
clang -Wall -Wextra -Werror -I. -DMOCK Tests/MockLink.c Tests/Session.c -o "$tmp/session"
for caseName in regular closed quit partial busy bad crash disconnect curve floor updatefail low high timeout hang stall; do
    "$tmp/session" "$tmp/mock" "$caseName" 2>"$tmp/log" || { cat "$tmp/log"; exit 1; }
    if [[ "$caseName" == curve ]]; then
        test "$(grep -c '^manual' "$tmp/log")" = 2
        test "$(grep -c '^target' "$tmp/log")" = 8
        for target in 3130 5087 7826 2739; do
            grep -q "^target0=$target$" "$tmp/log"
            grep -q "^target1=$target$" "$tmp/log"
        done
    fi
    if [[ "$caseName" == closed || "$caseName" == busy || "$caseName" == bad || "$caseName" == low || "$caseName" == high ]]; then
        test ! -s "$tmp/log"
    else
        grep -q '^auto0$' "$tmp/log"
        grep -q '^auto1$' "$tmp/log"
    fi
done
clang -I. -DMOCK -c Tests/MockLink.c -o "$tmp/Link.o"
swiftc -D BOREAL_TESTS -swift-version 5 -I. -import-objc-header Tests/Link.h Policy.swift Tests/AutoTest.swift "$tmp/Link.o" -o "$tmp/auto"
"$tmp/auto" "$tmp/mock"
clang -O2 -Wall -Wextra -Werror Tests/Peer.c Peer.c -framework Security -framework CoreFoundation -o "$tmp/peer"
codesign --force --options runtime -s - -i local.boreal.cooling "$tmp/peer"
"$tmp/peer" "$(codesign -dv -vv "$tmp/peer" 2>&1 | sed -n 's/^CDHash=//p')"
clang -I. -c Tests/Stub.c -o "$tmp/Stub.o"
clang -I. -Wall -Wextra -Werror -c Survey.c -o "$tmp/Survey.o"
swiftc -D BOREAL_TESTS -swift-version 5 -import-objc-header Link.h Policy.swift Languages.swift Translation.swift Engine.swift DisplayState.swift Login.swift Monitor.swift Portable.swift Throttling.swift Tests/Lifecycle.swift "$tmp/Stub.o" "$tmp/Survey.o" -framework AppKit -o "$tmp/lifecycle"
"$tmp/lifecycle" -coolingRequested YES
clang -I. -std=c11 -Wall -Wextra -Wno-unused-parameter -Werror -c Tests/Interrupt.c -o "$tmp/Interrupt.o"
swiftc -D BOREAL_TESTS -swift-version 5 -import-objc-header Tests/Interrupt.h Policy.swift Languages.swift Translation.swift Engine.swift DisplayState.swift Login.swift Monitor.swift Portable.swift Throttling.swift Tests/Interrupt.swift "$tmp/Interrupt.o" "$tmp/Survey.o" -framework AppKit -o "$tmp/interrupt"
"$tmp/interrupt" -coolingRequested YES
swiftc -swift-version 5 MacCaption.swift FanRotor.swift Tests/Display.swift -framework AppKit -framework QuartzCore -framework IOKit -o "$tmp/display"
"$tmp/display"
clang -I. -std=c11 -Wall -Wextra -Werror Tests/Survey.c "$tmp/Survey.o" -o "$tmp/survey"
"$tmp/survey"
clang -I. -c Tests/NoControl.c -o "$tmp/Blocked.o"
swiftc -D BOREAL_TESTS -swift-version 5 -import-objc-header Link.h Policy.swift Languages.swift Translation.swift Engine.swift DisplayState.swift Login.swift Monitor.swift Portable.swift Throttling.swift MacCaption.swift FanRotor.swift Chart.swift Controls.swift CurveEditor.swift Panel.swift UpdateLabels.swift Preferences.swift Tests/Monitoring.swift "$tmp/Blocked.o" "$tmp/Survey.o" -framework AppKit -framework IOKit -framework QuartzCore -o "$tmp/blocked"
"$tmp/blocked" -coolingRequested YES
swiftc -D BOREAL_TESTS -swift-version 5 -import-objc-header Link.h Policy.swift Languages.swift Translation.swift Engine.swift DisplayState.swift Login.swift Monitor.swift Portable.swift Throttling.swift MacCaption.swift FanRotor.swift Chart.swift Controls.swift CurveEditor.swift Panel.swift UpdateLabels.swift Preferences.swift WindowLink.swift UpdateSchedule.swift PanelHost.swift Tests/WindowTests.swift "$tmp/Stub.o" "$tmp/Survey.o" -framework AppKit -framework IOKit -framework QuartzCore -o "$tmp/windows"
"$tmp/windows" -coolingRequested YES
swiftc -D BOREAL_TESTS -swift-version 5 -import-objc-header Link.h Policy.swift Languages.swift Translation.swift Engine.swift DisplayState.swift Login.swift Monitor.swift Portable.swift Throttling.swift FanRotor.swift MenuBar.swift Tests/MenuBarTests.swift "$tmp/Stub.o" "$tmp/Survey.o" -framework AppKit -framework QuartzCore -o "$tmp/menu"
"$tmp/menu" -coolingRequested YES
for mode in client controller; do
    units=(Board.c Link.c)
    if [[ $mode == controller ]]; then units=(-DCONTROLLER); fi
    clang -std=c11 -Wall -Wextra -Werror -I. Tests/Boundaries.c "${units[@]}" -framework IOKit -framework CoreFoundation -o "$tmp/boundaries"
    "$tmp/boundaries"
done
swiftc -D BOREAL_PANEL -D BOREAL_TESTS -swift-version 5 -import-objc-header Link.h Policy.swift Languages.swift Translation.swift DisplayState.swift Portable.swift Throttling.swift MacCaption.swift FanRotor.swift Chart.swift Controls.swift CurveEditor.swift Panel.swift UpdateLabels.swift Preferences.swift WindowLink.swift PanelModel.swift Tests/Native.swift -framework AppKit -framework IOKit -framework QuartzCore -o "$tmp/native"
"$tmp/native"
clang -std=c11 -I. -Wall -Wextra -Wno-unused-parameter -Werror Tests/Lid.c -framework IOKit -framework CoreFoundation -o "$tmp/lid"
"$tmp/lid"
