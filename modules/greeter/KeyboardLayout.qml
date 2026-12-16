import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Caelestia.Config
import qs.components
import qs.services

// Current keyboard layout ("US", "MY", ...) in a corner of the screen; click to switch to the
// next one. Hidden unless the keyboard has more than one layout (see keyboard in local.lua).
RowLayout {
    id: root

    readonly property int layoutCount: (Hypr.keyboard?.layout ?? "").split(",").filter(l => l.trim() !== "").length
    // Short code from Caelestia's table, or the full name if it has no entry for this layout
    readonly property string code: Hypr.kbLayout !== "??" ? Hypr.kbLayout.toUpperCase() : Hypr.kbLayoutFull

    visible: layoutCount > 1
    spacing: Tokens.spacing.small

    MaterialIcon {
        text: "keyboard"
        color: Colours.palette.m3onSurfaceVariant
        fontStyle: Tokens.font.icon.size(Math.round(20)).build()
    }

    StyledText {
        animate: true
        text: root.code
        color: Colours.palette.m3onSurface
        font: Tokens.font.title.builders.medium.scale(0.7).build()
    }

    // Full layout name and how to switch, while the pointer is here
    StyledText {
        text: qsTr("%1 (click to switch)").arg(Hypr.kbLayoutFull)
        color: Colours.palette.m3onSurfaceVariant
        font: Tokens.font.title.builders.medium.scale(0.6).build()
        opacity: hover.hovered ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 150
            }
        }
    }

    HoverHandler {
        id: hover

        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        onTapped: switchProc.running = true
    }

    Process {
        id: switchProc

        // Same command Caelestia's own layout popout uses
        command: ["hyprctl", "switchxkblayout", "all", "next"]
    }
}
