# SPDX-License-Identifier: GPL-3.0-only
environmentCheck "${3:-}"
if absent "$app"; then
    absent "$store" || fail "Service already exists. Inspect the prior installation."
else
    # Package Installer can finish replacing the app before the service
    # transaction starts. Only the identical verified payload may repair
    # a missing pin or an intact previous service pair for the same user.
    node "$app" d 755
    current=$(codesign -dv -vv --arch arm64 "$app" 2>&1 | sed -n 's/^CDHash=//p')
    if [[ "$current" == "$digest" ]]; then
        checkBundle "$digest"
        if ! absent "$store"; then checkStore; fi
    else
        existingPair
    fi
    old=$(plutil -extract CFBundleVersion raw "$app/Contents/Info.plist")
    [[ "$old" =~ ^[0-9]+$ && "$old" -le "$build" ]] || fail "Refusing a downgrade."
fi
saveSession
