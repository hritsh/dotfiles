#!/bin/bash

# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title Toggle Projector
# @raycast.mode silent

# Optional parameters:
# @raycast.icon 📽️
# @raycast.packageName AirPlay
# @raycast.description Connect the HY300 projector over AirPlay as an extended display, or disconnect it

exec "$HOME/.config/raycast/airplay-display/run.sh" "HY300" toggle
