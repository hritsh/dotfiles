#!/bin/bash
# Build instant-focus, instant-follow and instant-space against InstantSpaceSwitcher's C library (MIT).
set -e
dir="${0%/*}"
iss="$HOME/src/InstantSpaceSwitcher"
[[ -d "$iss" ]] || git clone -q --depth 1 https://github.com/jurplel/InstantSpaceSwitcher.git "$iss"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for c in ISS event_serialize; do clang -O2 -c "$iss/Sources/ISS/$c.c" -I "$iss/Sources/ISS/include" -o "$tmp/$c.o"; done
build() { # main.swift output
	mkdir -p "${2%/*}" "$tmp/$1"
	cp "$dir/$1" "$tmp/$1/main.swift" # top-level code must live in main.swift
	swiftc -O "$tmp/$1/main.swift" "$dir/spaces.swift" "$dir/focus.swift" "$dir/focus-server.swift" "$tmp"/*.o -import-objc-header "$iss/Sources/ISS/include/ISS.h" \
		-framework ApplicationServices -framework IOKit \
		-F /System/Library/PrivateFrameworks -framework SkyLight -o "$2"
	# A certificate signature keeps the Accessibility grant across rebuilds; ad hoc ties it to one build.
	if security find-identity -p codesigning | grep -q "PopChat Local Signing"; then
		codesign -f -s "PopChat Local Signing" -i "local.${1%.swift}" "$2"
	fi
}
build instant-focus.swift "$HOME/.cache/raycast/instant-focus"
# Fixed path: macOS ties the Accessibility grant to it.
build instant-follow.swift "$HOME/.local/bin/instant-follow"
build instant-space.swift "$HOME/.local/bin/instant-space"
