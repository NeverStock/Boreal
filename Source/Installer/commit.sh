# SPDX-License-Identifier: GPL-3.0-only
# The package payload installs ONLY the signed app. Create the service files
# from the verified root-owned payload. Registration is a later user action.
environmentCheck "${3:-}"
consumeSession
checkBundle "$digest"
fullClient=$(openssl dgst -sha256 -r "$app/Contents/MacOS/Boreal")
[[ "${fullClient%% *}" == "$clientSHA" ]] || fail "Universal client checksum mismatch."
hash=$(openssl dgst -sha256 -r "$helper")
[[ "${hash%% *}" == "$helperSHA" ]] || fail "Controller checksum mismatch."
node "$tools" d 755
stage=$(mktemp -d "$tools/.boreal-stage.XXXXXXXX")
restore=no
cleanup() {
    if [[ $restore == previous ]]; then
        mv -f "$stage/oldHelper" "$store/BorealControl"
        mv -f "$stage/oldClient" "$store/client"
    elif [[ $restore == fresh ]]; then
        mv "$store" "$stage/new"
    fi
    rm -f "$stage/oldHelper" "$stage/oldClient" "$stage/new/client" "$stage/new/BorealControl"
    if [[ -d "$stage/new" ]]; then rmdir "$stage/new"; fi
    rmdir "$stage"
}
trap cleanup EXIT
trap 'exit 1' HUP INT TERM
install -d -o root -g wheel -m 755 "$stage/new"
install -o root -g wheel -m 755 "$helper" "$stage/new/BorealControl"
printf '%s %s\n' "$owner" "$digest" >"$stage/new/client"
chown root:wheel "$stage/new/client"
chmod 600 "$stage/new/client"
node "$stage/new/BorealControl" f 755
node "$stage/new/client" f 600
stagedHash=$(openssl dgst -sha256 -r "$stage/new/BorealControl")
[[ "${stagedHash%% *}" == "$helperSHA" ]] || fail "Staged controller checksum mismatch."
cmp -s "$helper" "$stage/new/BorealControl"
if absent "$store"; then
    mv "$stage/new" "$store"
    restore=fresh
else
    checkStore
    cp -p "$store/client" "$stage/oldClient"
    cp -p "$store/BorealControl" "$stage/oldHelper"
    restore=previous
    mv -f "$stage/new/BorealControl" "$store/BorealControl"
    mv -f "$stage/new/client" "$store/client"
fi
existingPair
[[ $(cat "$store/client") == "$owner $digest" ]]
environmentCheck "${3:-}"
restore=no
echo "Boreal files verified. Activate from the logged-in user's session."
