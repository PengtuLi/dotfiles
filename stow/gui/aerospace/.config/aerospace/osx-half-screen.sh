#!/usr/bin/env bash
# Snap the focused window to the left/right half of its monitor's visible area.
#
# Used by the cmd-[ / cmd-] bindings in aerospace.toml. We can't use
# `aerospace resize` here because all windows are configured as floating, and we
# can't rely on macOS' native window tiling either: its Window > Move & Resize
# items are disabled in apps such as Chrome. So resizing goes through the
# Accessibility API (System Events) instead.

set -euo pipefail

side="${1:-}"
case "$side" in
    left | right) ;;
    *)
        echo "usage: $(basename "$0") left|right" >&2
        exit 2
        ;;
esac

AEROSPACE="${AEROSPACE_BIN:-/opt/homebrew/bin/aerospace}"

# app-pid: process owning the focused window.
# monitor-appkit-nsscreen-screens-id: 1-based index into NSScreen.screens.
# Using AeroSpace's focused window/monitor keeps multi-display setups correct.
read -r app_pid screen_id < <(
    "$AEROSPACE" list-windows --focused \
        --format '%{app-pid} %{monitor-appkit-nsscreen-screens-id}'
)

# NSScreen.visibleFrame is in Cocoa coordinates (origin bottom-left) and excludes
# the menu bar and Dock. Convert it to the top-left-origin coordinates used by
# Accessibility (the same convention as AeroSpace's window coordinates).
read -r x y width height < <(
    /usr/bin/osascript -l JavaScript -e '
ObjC.import("AppKit");
function run(argv) {
    var screens = $.NSScreen.screens;
    var selected = screens.objectAtIndex(Number(argv[0]) - 1);
    var visible = selected.visibleFrame;

    // The screen whose frame starts at (0, 0) is the one AeroSpace calls "main".
    var mainHeight = screens.objectAtIndex(0).frame.size.height;
    for (var i = 0; i < screens.count; i++) {
        var frame = screens.objectAtIndex(i).frame;
        if (frame.origin.x === 0 && frame.origin.y === 0) {
            mainHeight = frame.size.height;
            break;
        }
    }

    return [
        Math.round(visible.origin.x),
        Math.round(mainHeight - (visible.origin.y + visible.size.height)),
        Math.round(visible.size.width),
        Math.round(visible.size.height)
    ].join(" ");
}
' "$screen_id"
)

# Left gets the smaller half when the usable width is odd; right takes the rest
# so the two halves always tile the screen without a gap.
left_width=$((width / 2))
if [ "$side" = "left" ]; then
    target_x="$x"
    target_width="$left_width"
else
    target_x=$((x + left_width))
    target_width=$((width - left_width))
fi

/usr/bin/osascript - "$app_pid" "$target_x" "$y" "$target_width" "$height" <<'EOF'
on run argv
    set targetPid to item 1 of argv as integer
    set targetX to item 2 of argv as integer
    set targetY to item 3 of argv as integer
    set targetWidth to item 4 of argv as integer
    set targetHeight to item 5 of argv as integer
    tell application "System Events"
        tell (first application process whose unix id is targetPid)
            set targetWindow to window 1
            set position of targetWindow to {targetX, targetY}
            set size of targetWindow to {targetWidth, targetHeight}
        end tell
    end tell
end run
EOF
