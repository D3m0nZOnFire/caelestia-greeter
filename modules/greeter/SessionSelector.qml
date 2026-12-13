import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

// Pill with the name of the session that will be started and arrows to switch it
// (also ↑/↓ on the keyboard). GreeterSurface places it and decides when it is shown.
StyledRect {
    id: root

    required property real centerScale
    required property GreetAuth auth

    color: Colours.tPalette.m3surfaceContainerHighest
    radius: Tokens.rounding.extraLarge
    implicitWidth: row.implicitWidth + Tokens.padding.large * 2
    implicitHeight: row.implicitHeight + Tokens.padding.medium * 2

    RowLayout {
        id: row

        anchors.centerIn: parent
        spacing: Tokens.spacing.medium

        IconButton {
            type: IconButton.Text
            icon: "expand_less"
            onClicked: root.auth.selectSession(-1)
        }

        MaterialIcon {
            text: "desktop_windows"
            color: Colours.palette.m3onSurfaceVariant
            fontStyle: Tokens.font.icon.size(Math.round(20 * root.centerScale)).build()
        }

        StyledText {
            animate: true
            text: root.auth.currentSession?.name ?? ""
            color: Colours.palette.m3onSurface
            font: Tokens.font.title.builders.medium.scale(root.centerScale).build()
        }

        IconButton {
            type: IconButton.Text
            icon: "expand_more"
            onClicked: root.auth.selectSession(1)
        }
    }
}
