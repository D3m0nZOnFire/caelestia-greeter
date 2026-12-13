import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

// Name of the session that will be started, with arrows to switch (also ↑/↓ on the keyboard).
// Hidden unless there is more than one session to choose from.
RowLayout {
    id: root

    required property real centerScale
    required property GreetAuth auth

    visible: auth.sessions.length > 1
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
