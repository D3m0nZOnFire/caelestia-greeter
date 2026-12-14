import QtQuick
import QtQuick.Layouts
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services

// Power off / restart / sleep, in a corner of the screen. Each button needs a second click
// within a few seconds, so a stray click on the login screen can't switch the machine off.
RowLayout {
    id: root

    required property GreetAuth auth

    // Action waiting for its confirming click ("" when none)
    property string pending

    readonly property var actions: [
        {
            action: "poweroff",
            icon: "power_settings_new",
            confirm: qsTr("Click again to power off")
        },
        {
            action: "reboot",
            icon: "restart_alt",
            confirm: qsTr("Click again to restart")
        },
        {
            action: "suspend",
            icon: "bedtime",
            confirm: qsTr("Click again to sleep")
        }
    ]
    readonly property string message: auth.powerError || (actions.find(a => a.action === pending)?.confirm ?? "")

    function activate(action: string): void {
        if (pending === action) {
            pending = "";
            confirmTimer.stop();
            auth.power(action);
        } else {
            pending = action;
            confirmTimer.restart();
        }
    }

    spacing: Tokens.spacing.medium

    StyledText {
        text: root.message
        visible: root.message !== ""
        color: root.auth.powerError ? Colours.palette.m3error : Colours.palette.m3onSurfaceVariant
        font: Tokens.font.title.builders.medium.scale(0.6).build()
    }

    Repeater {
        model: root.actions

        IconButton {
            required property var modelData

            type: IconButton.Text
            icon: modelData.icon
            enabled: !root.auth.passwd.active && !root.auth.succeeded
            onClicked: root.activate(modelData.action)
        }
    }

    Timer {
        id: confirmTimer

        interval: 3000
        onTriggered: root.pending = ""
    }
}
