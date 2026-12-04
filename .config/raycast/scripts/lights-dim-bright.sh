#!/bin/bash

# Required parameters:
# @raycast.schemaVersion 1
# @raycast.title Lights 10% ↔ 100%
# @raycast.mode silent

# Optional parameters:
# @raycast.icon 🔆
# @raycast.packageName Lights
# @raycast.description Switch the LED strip between 10% and 100% brightness (via the Air's listener, so it shares the Bluetooth bridge)

# One ssh round trip: read the Air's saved brightness, send the other level, print it
reply=$(ssh -o ConnectTimeout=3 -o BatchMode=yes air 'b=$(python3 -c "import json;print(int(float(json.load(open(\"/Users/hritish/led-lights/lights-config.json\")).get(\"brightness\",100))))"); [ "$b" -gt 50 ] && n=10 || n=100; r=$(echo "{\"action\": \"brightness\", \"brightness\": $n}" | nc -w 30 127.0.0.1 47321); echo "$r $n"' 2>/dev/null)
if [[ "$reply" == ok\ * ]]; then
	echo "Lights ${reply#ok }%"
	exit 0
fi
# Air listener unreachable: talk to the light directly from this Mac, using this Mac's saved state
cfg=~/Documents/cs/agents/bojialed-investigation/lights-config.json
b=$(python3 -c "import json;print(int(float(json.load(open('$cfg')).get('brightness',100))))" 2>/dev/null)
[[ "${b:-100}" -gt 50 ]] && n=10 || n=100
~/Documents/cs/agents/bojialed-investigation/lights brightness "$n" >/dev/null 2>&1 \
	&& echo "Lights ${n}% (direct)" || { echo "Couldn't reach the lights"; exit 1; }
