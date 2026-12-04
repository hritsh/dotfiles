#!/bin/bash

# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title Quick Chat in Cra
# @raycast.mode silent

# Optional parameters:
# @raycast.icon 💬
# @raycast.packageName Cra Tabs
# @raycast.description Open a ChatGPT temporary chat in a floating Cra Little Window

exec "$HOME/.config/raycast/cra-tab/run.sh" little "https://chatgpt.com/?temporary-chat=true" 760 560
