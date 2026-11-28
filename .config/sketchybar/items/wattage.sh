#!/usr/bin/env bash

COLOR="$YELLOW"

sketchybar --add item wattage right \
  --set wattage \
  icon="" \
  icon.color="$COLOR" \
  icon.padding_left=10 \
  label.color="$COLOR" \
  label.padding_right=10 \
  background.height=26 \
  background.corner_radius="$CORNER_RADIUS" \
  background.padding_right=5 \
  background.border_width="$BORDER_WIDTH" \
  background.border_color="$COLOR" \
  background.color="$BAR_COLOR" \
  background.drawing=on \
  click_script="$PLUGIN_DIR/sidecar_toggle.sh"

# A resident helper reads the SMC every 3 s and updates the label over SketchyBar's mach port,
# instead of spawning bash + wattsec-cli + awk + sketchybar on every tick.
listener="$HOME/.cache/sketchybar/wattage-listener"
mkdir -p "${listener%/*}"
pkill -f "^$listener " 2>/dev/null
srcs=("$PLUGIN_DIR/wattage_listener.swift" "$PLUGIN_DIR/SMC.swift" "$PLUGIN_DIR/sbar_mach.c" "$PLUGIN_DIR/sbar_mach.h")
stale=0
[[ -x "$listener" ]] || stale=1
for f in "${srcs[@]}"; do [[ "$f" -nt "$listener" ]] && stale=1; done
if (( stale )); then
	tmp=$(mktemp -d)
	mkdir "$tmp/m" && cp "$PLUGIN_DIR/wattage_listener.swift" "$tmp/m/main.swift" &&
		clang -O2 -c "$PLUGIN_DIR/sbar_mach.c" -o "$tmp/sbar_mach.o" &&
		swiftc -O "$tmp/m/main.swift" "$PLUGIN_DIR/SMC.swift" "$tmp/sbar_mach.o" \
			-import-objc-header "$PLUGIN_DIR/sbar_mach.h" -o "$tmp/wattage-listener" 2>/dev/null &&
		mv -f "$tmp/wattage-listener" "$listener"
	rm -rf "$tmp"
fi
if [[ -x "$listener" ]]; then
	nohup "$listener" wattage "$PPID" </dev/null >/dev/null 2>&1 &
	disown
else # build failed: fall back to the old per-tick script
	sketchybar --set wattage update_freq=3 script="$PLUGIN_DIR/wattage.sh"
fi
