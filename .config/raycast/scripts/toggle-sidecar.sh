#!/bin/bash

# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title Toggle iPad Sidecar
# @raycast.mode silent

# Optional parameters:
# @raycast.icon 📱
# @raycast.packageName Sidecar
# @raycast.description Connect the iPad as a Sidecar display, or disconnect it if it's already one

launcher="$HOME/.local/bin/SidecarLauncher"
device="iPad"
[[ -x "$launcher" ]] || { echo "SidecarLauncher not found"; exit 1; }
if "$HOME/.cache/sketchybar/sidecar-display" >/dev/null 2>&1 || system_profiler SPDisplaysDataType 2>/dev/null | grep -q "Sidecar Display"; then
	"$launcher" disconnect "$device" >/dev/null 2>&1 && echo "iPad disconnected" || { echo "Couldn't disconnect iPad"; exit 1; }
else
	"$launcher" connect "$device" >/dev/null 2>&1 && echo "iPad connected" || { echo "No iPad found"; exit 1; }
fi
