#!/bin/bash
# Shared runner for the "Open … in Cra" script commands: builds cra-tab if needed.
# Usage: run.sh N   (selects tab N of Cra's active space; favorites come first)
dir="$HOME/.config/raycast/cra-tab"
bin="$HOME/.cache/raycast/cra-tab"
if [[ ! -x "$bin" || "$dir/cra-tab.swift" -nt "$bin" ]]; then
	mkdir -p "${bin%/*}" && swiftc -O "$dir/cra-tab.swift" -o "$bin" || exit 1
fi
exec "$bin" "$1"
