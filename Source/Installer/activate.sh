#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# Login and background registration must happen in the user's GUI session.
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
unset CDPATH
cd -P "$(dirname "$0")"
source ./guards.sh
[[ $EUID != 0 && $(stat -f %u /dev/console) == "$EUID" ]] || fail "Use the logged-in account."
[[ $(sysctl -n hw.model) == Mac17,9 && $(uname -m) == arm64 ]] || fail "Monitoring only."
if pgrep -x Boreal >/dev/null || pgrep -x BorealPanel >/dev/null || pgrep -x BorealControl >/dev/null; then fail "Quit Boreal first."; fi
exe="$app/Contents/MacOS/Boreal"
node "$tools" d 755
node "$app" d 755
node "$store" d 755
node "$store/client" f 600
node "$store/BorealControl" f 755
digest=$(codesign -dv -vv --arch arm64 "$app" 2>&1 | sed -n 's/^CDHash=//p')
[[ "$digest" =~ ^[0-9a-f]{40}$ ]] || fail "Invalid client identity."
checkBundle "$digest"
cmp -s "$helper" "$store/BorealControl" || fail "Reinstall the matching package."
if [[ ${1:-} == --check-only ]]; then exit 0; fi
if [[ ${1:-} == --unregister ]]; then
    "$exe" --disable-login
    "$exe" --unregister-service
    exit 0
fi
before=$("$exe" --service-status)
rc=0
"$exe" --register-service || rc=$?
case $rc in
    0) ;;
    2) echo "Allow Boreal under Login Items, then reopen Boreal Installer to finish."; exit 2 ;;
    *) fail "Registration failed. Check System Settings." ;;
esac
# No manual speed is requested. Undo only a registration created by this run.
for i in {1..10}; do
    if [[ -S /private/var/run/local.boreal.fans.sock ]] && "$exe" --verify-service; then
        echo "Service ready. Auto cooling and login preferences were left unchanged."
        exit 0
    fi
    sleep 1
done
if [[ $before == 'fans=0 '* || $before == 'fans=3 '* ]]; then
    "$exe" --unregister-service || echo "Check the service in Login Items." >&2
fi
fail "Automatic-mode handshake failed. Close other fan utilities. Do not enable control."
