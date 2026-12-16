#!/bin/sh
# Keyboard layout setting: hyprland.lua reads greeter_keyboard from local.lua, the example documents it,
# and the indicator is wired in. (Static checks: there is no Hyprland or Quickshell here to run it.)
. "$(dirname "$0")/lib.sh"
root=$(cd "$(dirname "$0")/.." && pwd)
lua=$(cat "$root/hyprland.lua")

check_contains "layout comes from local.lua, default us" 'kb_layout          = kb.layout or "us"' "$lua"
check_contains "variant is configurable" 'kb_variant         = kb.variant' "$lua"
check_contains "options are configurable" 'kb_options         = kb.options' "$lua"
# local.lua must be loaded before the settings are read
first=$(grep -n 'dofile' "$root/hyprland.lua" | head -1 | cut -d: -f1)
second=$(grep -n 'greeter_keyboard' "$root/hyprland.lua" | head -1 | cut -d: -f1)
[ "$first" -lt "$second" ] && order=before || order=after
check "local.lua is loaded before greeter_keyboard is read" "before" "$order"
check_contains "the example documents greeter_keyboard" 'greeter_keyboard = {' "$(cat "$root/local.lua.example")"
check_contains "the surface shows the indicator" 'KeyboardLayout {' "$(cat "$root/modules/greeter/GreeterSurface.qml")"
check_contains "the indicator hides with a single layout" 'visible: layoutCount > 1' "$(cat "$root/modules/greeter/KeyboardLayout.qml")"
check_contains "switching uses hyprctl" '"hyprctl", "switchxkblayout", "all", "next"' "$(cat "$root/modules/greeter/KeyboardLayout.qml")"

for f in "$root"/modules/greeter/KeyboardLayout.qml "$root"/modules/greeter/GreeterSurface.qml; do
    o=$(tr -cd '{' < "$f" | wc -c); c=$(tr -cd '}' < "$f" | wc -c)
    check "braces balance in $(basename "$f")" "$o" "$c"
done
finish
