#!/bin/bash

# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title Open ChatGPT in Cra
# @raycast.mode silent

# Optional parameters:
# @raycast.icon 💬
# @raycast.packageName Cra Tabs
# @raycast.description Jump to the ChatGPT favorite (4th tab of the current space) in Cra, without the Spaces animation

exec "$HOME/.config/raycast/cra-tab/run.sh" 4
