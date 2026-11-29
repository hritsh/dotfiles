#!/bin/bash
# Build airplay-display on first use (or after edits), then run it.
dir="${0%/*}"
bin="$HOME/.cache/raycast/airplay-display"
if [[ ! -x "$bin" || "$dir/airplay-display.swift" -nt "$bin" ]]; then
	mkdir -p "${bin%/*}"
	swiftc -O "$dir/airplay-display.swift" -o "$bin" || exit 1
fi
exec "$bin" "$@"
