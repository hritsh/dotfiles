#!/usr/bin/env bash
# macOS treats any AirPlay screen as "sharing the display" and silences
# notifications, even when it only extends the desktop. Allow them while an
# external screen is extending, and keep them off otherwise (mirroring, sharing).
# Runs from ipad_display.sh on display_change.
helper="$HOME/.cache/sketchybar/sidecar-display"
domain="$HOME/Library/Group Containers/group.com.apple.usernoted/Library/Preferences/group.com.apple.usernoted"
state="$HOME/.cache/sketchybar/notif-sharing"
want=true # dndMirrored: true = Notifications Off when mirroring or sharing
"$helper" extended && want=false
[[ "$(cat "$state" 2>/dev/null)" == "$want" ]] && exit 0
tmp=$(mktemp) || exit 1
trap 'rm -f "$tmp"' EXIT
defaults export "$domain" - | plutil -extract dnd_prefs raw -o - - | base64 -d > "$tmp" || exit 1
[[ "$(plutil -extract dndMirrored raw -o - "$tmp")" == "$want" ]] || {
	plutil -replace dndMirrored -bool "$want" "$tmp" &&
		plutil -convert binary1 "$tmp" &&
		defaults write "$domain" dnd_prefs -data "$(xxd -p "$tmp" | tr -d '\n')" &&
		killall usernoted 2>/dev/null # it rereads the setting on launch
}
echo "$want" > "$state"
