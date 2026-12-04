#!/bin/bash

# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title Lights Red ↔ Orange
# @raycast.mode silent

# Optional parameters:
# @raycast.icon 🟠
# @raycast.packageName Lights
# @raycast.description Swap the LED strip between red and orange (via the Air's listener, so it shares the Bluetooth bridge)

reply=$(ssh -o ConnectTimeout=3 -o BatchMode=yes air "echo '{\"action\": \"red_orange\"}' | nc -w 30 127.0.0.1 47321" 2>/dev/null)
if [[ "$reply" == ok ]]; then
	color=$(ssh -o ConnectTimeout=3 -o BatchMode=yes air "python3 -c 'import json;print(json.load(open(\"/Users/hritish/led-lights/lights-config.json\"))[\"color\"])'" 2>/dev/null)
	echo "Lights ${color:-switched}"
	exit 0
fi
# Air listener unreachable: talk to the light directly from this Mac, using this Mac's saved state
cfg=~/Documents/cs/agents/bojialed-investigation/lights-config.json
if [[ $(python3 -c "import json;print(json.load(open('$cfg')).get('color'))" 2>/dev/null) == red ]]; then
	~/.local/bin/lon >/dev/null 2>&1 && echo "Lights orange (direct)" || { echo "Couldn't reach the lights"; exit 1; }
else
	~/.local/bin/lred >/dev/null 2>&1 && echo "Lights red (direct)" || { echo "Couldn't reach the lights"; exit 1; }
fi
