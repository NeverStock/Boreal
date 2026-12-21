# SPDX-License-Identifier: GPL-3.0-only
environmentCheck "${3:-}"
existingPair
[[ $(cat "$store/client") == "$owner $digest" ]] || fail "Wrong removal package."
if launchctl print system/local.boreal.cooling.fans >/dev/null 2>&1 ||
   launchctl print "gui/$owner/local.boreal.cooling.start" >/dev/null 2>&1; then
    fail "Disable auto-start and unregister the service as the console user first."
fi
# Only these two pinned files belong to the service. launchd owns its socket.
rm "$store/client" "$store/BorealControl"
rmdir "$store"
echo "Service files removed. Move the application to Trash to finish."
