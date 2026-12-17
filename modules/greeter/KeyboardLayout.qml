import QtQuick
import Quickshell
import Quickshell.Io
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.services

// Current keyboard layout ("US", "MY", ...) in a corner of the screen; click to switch to the
// next one. Hidden unless the keyboard has more than one layout (see greeter_keyboard in local.lua).
Item {
    id: root

    readonly property int layoutCount: (Hypr.keyboard?.layout ?? "").split(",").filter(l => l.trim() !== "").length
    // xkb description ("Malay (Jawi, Arabic Keyboard)") -> layout code ("my"), filled from xkb's rules file
    property var codes: ({})
    readonly property string fullName: Hypr.kbLayoutFull
    readonly property string code: codes[fullName]?.toUpperCase() ?? fullName

    // <parseKeymaps>
    // Reads xkb's base.lst: a "! layout" section of "  code   Description" lines and a "! variant"
    // section of "  variant   code: Description" lines. Descriptions may contain commas and
    // other punctuation. Returns { description: code }; a layout's own description wins over a
    // variant's, so "English (US)" is "us" and not some variant.
    function parseKeymaps(text) {
        const out = {};
        const section = name => {
            const m = text.match(new RegExp("! " + name + "\\n([\\s\\S]*?)(?:\\n\\s*\\n|$)"));
            return m ? m[1].split("\n") : [];
        };
        for (const line of section("layout")) {
            const m = line.match(/^\s*(\S+)\s+(\S.*)$/);
            if (m && !(m[2] in out))
                out[m[2]] = m[1];
        }
        for (const line of section("variant")) {
            const m = line.match(/^\s*(\S+)\s+(\S+): (\S.*)$/);
            if (m && !(m[3] in out))
                out[m[3]] = m[2];
        }
        return out;
    }
    // </parseKeymaps>

    visible: layoutCount > 1
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    RowLayout {
        id: row

        spacing: Tokens.spacing.small

        MaterialIcon {
            text: "keyboard"
            color: Colours.palette.m3onSurfaceVariant
            fontStyle: Tokens.font.icon.size(20).build()
        }

        StyledText {
            animate: true
            text: root.code
            color: Colours.palette.m3onSurface
            font: Tokens.font.title.builders.medium.scale(0.7).build()
        }
    }

    // Full layout name, above the badge while the pointer is on it
    StyledText {
        anchors.left: parent.left
        anchors.bottom: parent.top
        anchors.bottomMargin: Tokens.spacing.small

        text: qsTr("%1: click to switch").arg(root.fullName)
        color: Colours.palette.m3onSurfaceVariant
        font: Tokens.font.title.builders.medium.scale(0.55).build()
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

    FileView {
        path: Quickshell.env("CAELESTIA_XKB_RULES_PATH") || "/usr/share/X11/xkb/rules/base.lst"
        onLoaded: root.codes = root.parseKeymaps(text())
    }
}
