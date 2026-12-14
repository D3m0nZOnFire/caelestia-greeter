import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.services

// Small pill under the password field with the name of the session that will be started
// and arrows to switch it (also ↑/↓ on the keyboard). Hidden unless there is a choice.
StyledRect {
    id: root

    required property real centerScale
    required property GreetAuth auth

    readonly property real iconSize: Math.round(16 * centerScale)

    visible: auth.sessions.length > 1
    color: Colours.tPalette.m3surfaceContainerHighest
    radius: Tokens.rounding.extraLarge
    implicitWidth: row.implicitWidth + Tokens.padding.medium * 2
    implicitHeight: row.implicitHeight + Math.round(Tokens.padding.medium / 2) * 2

    RowLayout {
        id: row

        anchors.centerIn: parent
        spacing: Tokens.spacing.medium

        MaterialIcon {
            text: "expand_less"
            color: Colours.palette.m3onSurfaceVariant
            fontStyle: Tokens.font.icon.size(root.iconSize).build()

            MouseArea {
                anchors.fill: parent
                anchors.margins: -Math.round(Tokens.padding.medium / 2)
                cursorShape: Qt.PointingHandCursor
                onClicked: root.auth.selectSession(-1)
            }
        }

        StyledText {
            animate: true
            text: root.auth.currentSession?.name ?? ""
            color: Colours.palette.m3onSurface
            font: Tokens.font.title.builders.medium.scale(root.centerScale * 0.75).build()
        }

        MaterialIcon {
            text: "expand_more"
            color: Colours.palette.m3onSurfaceVariant
            fontStyle: Tokens.font.icon.size(root.iconSize).build()

            MouseArea {
                anchors.fill: parent
                anchors.margins: -Math.round(Tokens.padding.medium / 2)
                cursorShape: Qt.PointingHandCursor
                onClicked: root.auth.selectSession(1)
            }
        }
    }

    // Mouse wheel over the pill switches sessions: one step per wheel notch, so a touchpad's
    // stream of small scroll events doesn't spin through the list
    WheelHandler {
        property real accumulated

        onWheel: event => {
            accumulated += event.angleDelta.y;
            while (Math.abs(accumulated) >= 120) {
                root.auth.selectSession(accumulated > 0 ? -1 : 1);
                accumulated -= accumulated > 0 ? 120 : -120;
            }
        }
    }

    HoverHandler {
        id: hover
    }

    // Shown under the pill while the pointer is on it
    StyledText {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.bottom
        anchors.topMargin: Math.round(Tokens.padding.medium / 2)

        text: qsTr("↑ ↓ or scroll to change")
        color: Colours.palette.m3onSurfaceVariant
        font: Tokens.font.title.builders.medium.scale(root.centerScale * 0.55).build()
        opacity: hover.hovered ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: 150
            }
        }
    }
}
