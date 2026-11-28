#!/bin/bash

# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title Toggle Lights
# @raycast.mode silent

# Optional parameters:
# @raycast.icon 💡
# @raycast.packageName Lights
# @raycast.description Turn the LED strip on or off (via the Air's listener, so it shares the Bluetooth bridge)

action=toggle
reply=$(ssh -o ConnectTimeout=3 -o BatchMode=yes air "echo '{\"action\": \"$action\"}' | nc -w 15 127.0.0.1 47321" 2>/dev/null)
if [[ "$reply" == ok ]]; then
	power=$(ssh -o ConnectTimeout=3 -o BatchMode=yes air "python3 -c 'import json;print(json.load(open(\"/Users/hritish/led-lights/lights-config.json\"))[\"power\"])'" 2>/dev/null)
	[[ "$power" == True ]] && echo "Lights on" || echo "Lights off"
	exit 0
fi
# Air listener unreachable: talk to the light directly from this Mac, using this Mac's saved state
cfg=~/Documents/cs/agents/bojialed-investigation/lights-config.json
if [[ $(python3 -c "import json;print(json.load(open('$cfg')).get('power'))" 2>/dev/null) == True ]]; then
	~/.local/bin/loff >/dev/null 2>&1 && echo "Lights off (direct)" || { echo "Couldn't reach the lights"; exit 1; }
else
	color=$(python3 -c "import json;print(json.load(open('$cfg')).get('color','orange'))" 2>/dev/null)
	~/Documents/cs/agents/bojialed-investigation/lights "${color:-orange}" --brightness 100 --force-on >/dev/null 2>&1 \
		&& echo "Lights on (direct)" || { echo "Couldn't reach the lights"; exit 1; }
fi
