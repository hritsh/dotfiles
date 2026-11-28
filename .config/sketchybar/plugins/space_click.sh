#!/usr/bin/env bash
# Switch to a Space without the slide, using instant-space (built by
# ~/.config/raycast/instant-focus/build.sh; no yabai). Falls back to macOS's own
# "Switch to Desktop N" shortcuts: ctrl+option+N (1-10), ctrl+option+shift+N (11-16).

sid=$1
"$HOME/.local/bin/instant-space" "$sid" 2>/dev/null && exit 0

codes=(29 18 19 20 21 23 22 26 28 25) # key codes for 0-9
((sid >= 1 && sid <= 16)) || exit 0
mods="control down, option down"
digit=$((sid % 10))
if ((sid > 10)); then
	mods+=", shift down"
	digit=$((sid - 10))
fi
osascript -e "tell application \"System Events\" to key code ${codes[$digit]} using {$mods}"
