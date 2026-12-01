#!/bin/bash
# Shared runner for the Focus script commands: builds instant-focus if needed.
dir="$HOME/.config/raycast/instant-focus"
bin="$HOME/.cache/raycast/instant-focus"
socket="$HOME/.cache/raycast/focus.sock"
if [[ -S "$socket" && "$1" != *$'\n'* ]]; then
    reply=$(printf '%s\n' "$1" | /usr/bin/nc -w 1 -U "$socket" 2>/dev/null)
    [[ "$reply" == OK ]] && exit 0
fi
if [[ ! -x "$bin" || "$dir/instant-focus.swift" -nt "$bin" || "$dir/spaces.swift" -nt "$bin" || "$dir/focus.swift" -nt "$bin" || "$dir/focus-server.swift" -nt "$bin" ]]; then
	"$dir/build.sh" || exit 1
fi
exec "$bin" "$1"
