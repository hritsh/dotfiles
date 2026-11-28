#!/usr/bin/env bash

sketchybar --set "$NAME" icon="" label="$("${0%/*}/wattsec-cli" | awk '{printf "%.2fW", $1}')"