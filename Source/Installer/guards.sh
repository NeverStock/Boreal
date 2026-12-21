# SPDX-License-Identifier: GPL-3.0-only
# These functions are included in each local Installer script at build time.
# All destinations are fixed. Never run an executable from the app as root.
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
export LC_ALL=C
umask 077
app=/Applications/Boreal.app
tools=/Library/PrivilegedHelperTools
store="$tools/local.boreal.cooling"
helper="$app/Contents/Helpers/BorealControl"
fail() { echo "Boreal: $*" >&2; exit 1; }
absent() { [[ ! -e "$1" && ! -L "$1" ]]; }
node() {
    local item=$1 kind=$2 bits=$3
    [[ ! -L "$item" ]] || fail "Unexpected link at $item"
    case "$kind" in
        d) [[ -d "$item" ]] || fail "Expected directory at $item" ;;
        f) [[ -f "$item" && $(stat -f %l "$item") == 1 ]] || fail "Expected single regular file at $item" ;;
    esac
    [[ $(stat -f %u:%g:%Lp "$item") == "0:0:$bits" ]] || fail "Unexpected permissions at $item"
    [[ $(ls -ldne "$item" | wc -l) -eq 1 ]] || fail "Unexpected ACL at $item"
}
environmentCheck() {
    [[ $EUID == 0 && "$1" == / ]] || fail "Installer requires the startup volume."
    [[ $owner =~ ^[1-9][0-9]{2,9}$ && $owner -ge 501 && $owner -lt 4294967295 && $(stat -f %u /dev/console) == "$owner" ]] || fail "Wrong console user."
    [[ $(sysctl -n hw.model) == Mac17,9 && $(uname -m) == arm64 ]] || fail "This Mac is not eligible for fan control."
    [[ "$digest" =~ ^[0-9a-f]{40}$ && "$helperSHA" =~ ^[0-9a-f]{64}$ && "$clientSHA" =~ ^[0-9a-f]{64}$ ]] || fail "Missing build identity."
    [[ ! -L /Applications && -d /Applications && $(stat -f %u /Applications) == 0 ]] || fail "Unexpected Applications directory."
    [[ ! -L /Library && -d /Library && $(stat -f %u /Library) == 0 ]] || fail "Unexpected Library directory."
    if ! absent "$tools"; then node "$tools" d 755; fi
    if pgrep -x Boreal >/dev/null || pgrep -x BorealPanel >/dev/null || pgrep -x BorealControl >/dev/null; then
        fail "Quit Boreal and wait for automatic fan control before proceeding."
    fi
    absent /Library/LaunchDaemons/local.boreal.cooling.control.plist || fail "Remove the legacy service first."
}
checkStore() {
    node "$store" d 755
    node "$store/client" f 600
    node "$store/BorealControl" f 755
    [[ $(find "$store" -mindepth 1 -maxdepth 1 -print | wc -l) -eq 2 ]] || fail "Unexpected service files."
    local record
    record=$(cat "$store/client")
    [[ "$record" == "$owner "* && "${record#* }" =~ ^[0-9a-f]{40}$ ]] || fail "Unknown service owner."
    printf '%s\n' "$record" | cmp -s - "$store/client" || fail "Malformed client file."
}
checkBundle() {
    local expected=$1 bad
    node "$app" d 755
    bad=$(find "$app" \( ! -user root -o ! -group wheel -o -perm -002 -o -perm -020 -o -perm -4000 -o -perm -2000 -o \( ! -type f ! -type d \) -o \( -type f ! -links 1 \) \) -print)
    [[ -z "$bad" ]] || fail "Unexpected bundle contents or permissions."
    node "$app/Contents" d 755
    node "$app/Contents/MacOS" d 755
    node "$app/Contents/Helpers" d 755
    node "$app/Contents/Helpers/BorealStart" f 755
    node "$app/Contents/MacOS/Boreal" f 755
    if [[ $(plutil -extract CFBundleVersion raw "$app/Contents/Info.plist") -ge 31 ]]; then
        node "$app/Contents/MacOS/BorealPanel" f 755
        codesign --verify --strict --all-architectures '-R=identifier "local.boreal.panel"' "$app/Contents/MacOS/BorealPanel"
    fi
    node "$helper" f 755
    codesign --verify --deep --strict --all-architectures "$app"
    codesign --verify --strict --architecture arm64 "-R=identifier \"local.boreal.cooling\" and cdhash H\"$expected\"" "$app"
    codesign --verify --strict '-R=identifier "local.boreal.helper"' "$helper"
    codesign --verify --strict '-R=identifier "local.boreal.cooling.start"' "$app/Contents/Helpers/BorealStart"
}
existingPair() {
    checkStore
    local record
    record=$(cat "$store/client")
    checkBundle "${record#* }"
    cmp -s "$helper" "$store/BorealControl" || fail "Existing service mismatch."
}

# A portable package must bind both privileged phases to the same console
# user. The marker is created only in the verified, root-owned tools folder.
saveSession() {
    if absent "$tools"; then install -d -o root -g wheel -m 755 "$tools"; fi
    node "$tools" d 755
    local marker="$tools/.local.boreal.cooling.pending" fresh
    if ! absent "$marker"; then node "$marker" f 600; fi
    fresh=$(mktemp "$tools/.boreal-session.XXXXXXXX")
    printf '%s %s\n' "$owner" "$digest" >"$fresh"
    chown root:wheel "$fresh"
    node "$fresh" f 600
    mv -f "$fresh" "$marker"
}
consumeSession() {
    local marker="$tools/.local.boreal.cooling.pending"
    node "$tools" d 755
    node "$marker" f 600
    printf '%s %s\n' "$owner" "$digest" | cmp -s - "$marker" || fail "Active user or package changed."
    rm "$marker"
}
