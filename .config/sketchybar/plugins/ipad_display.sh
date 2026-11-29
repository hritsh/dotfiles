#!/usr/bin/env bash
# Put the inline usage bars on whichever SketchyBar display is the Sidecar iPad.
# The bar itself only shows on the built-in display and the iPad, not on
# projectors or other AirPlay screens.
# Runs at startup and on display_change; hides them when there's no iPad.
PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
helper="$HOME/.cache/sketchybar/sidecar-display"
source="${0%/*}/sidecar_display.swift"
if [[ ! -x "$helper" || "$source" -nt "$helper" ]]; then
	mkdir -p "${helper%/*}"
	swiftc -O "$source" -o "$helper" 2>/dev/null || exit 1
fi
items=(session_limits.claude.inline session_limits.codex.inline)
args=()
if id=$("$helper") && n=$(sketchybar --query displays | jq -r --argjson id "$id" '.[] | select(.DirectDisplayID == $id) | ."arrangement-id"') && [[ -n "$n" ]]; then
	for item in "${items[@]}"; do args+=(--set "$item" display="$n" drawing=on); done
	args+=(--bar display="1,$n")
else
	for item in "${items[@]}"; do args+=(--set "$item" drawing=off); done
	args+=(--bar display=main)
fi
sketchybar "${args[@]}"

"${0%/*}/notif_sharing.sh"
