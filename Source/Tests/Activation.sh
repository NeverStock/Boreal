#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# Exercise the registration state machine only against a disposable fake app.
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
unset CDPATH
cd -P "$(dirname "$0")/.."
[[ $EUID != 0 ]] || exit 1
q=$(mktemp -d /private/tmp/BorealActivation.XXXXXXXX)
trap 'rm -rf -- "$q"' EXIT
export q
mkdir -p "$q/App/Contents/MacOS" "$q/store"
sed 's#-S /private/var/run/local.boreal.fans.sock#-f "$q/fakeSocket"#' Installer/activate.sh >"$q/activate"
grep -q 'fakeSocket' "$q/activate"
cat >"$q/guards.sh" <<'SH'
app="$q/App"
store="$q/store"
tools="$q"
helper="$q/helper"
stat() { echo "$EUID"; }
sysctl() { echo Mac17,9; }
uname() { echo arm64; }
pgrep() { return 1; }
sleep() { :; }
codesign() { printf 'CDHash=%040d\n' 1; }
checkBundle() { [[ $app == "$q/App" ]]; }
node() { :; }
fail() { exit 1; }
SH
cat >"$q/App/Contents/MacOS/Boreal" <<'SH'
#!/bin/bash
echo "$1" >>"$q/events"
case "$1" in
    --service-status) echo "fans=$prior login=1" ;;
    --register-service) [[ $scenario == pending ]] && exit 2; exit 0 ;;
    --verify-service) [[ $scenario == ready ]] ;;
    --disable-login|--unregister-service) exit 0 ;;
    *) exit 1 ;;
esac
SH
chmod 755 "$q/App/Contents/MacOS/Boreal"
touch "$q/helper" "$q/store/BorealControl" "$q/fakeSocket"
runCase() {
    : >"$q/events"
    local rc=0
    prior=$1 scenario=$2 /bin/bash "$q/activate" >"$q/out" 2>&1 || rc=$?
    [[ $rc == "$3" ]]
}
runCase 0 ready 0
[[ $(cat "$q/events") == $'--service-status\n--register-service\n--verify-service' ]]
echo 'PASS: simulated approval completes one handshake with no cooling command'
runCase 0 pending 2
[[ $(cat "$q/events") == $'--service-status\n--register-service' ]]
echo 'PASS: pending system approval pauses activation'
runCase 0 failed 1
[[ $(tail -1 "$q/events") == --unregister-service ]]
runCase 1 failed 1
[[ $(tail -1 "$q/events") == --verify-service ]]
echo 'PASS: failed handshake rolls back only a new registration'
echo changed >"$q/helper"
runCase 0 ready 1
[[ ! -s "$q/events" ]]
echo 'PASS: mismatched worker stops activation before contacting app'
