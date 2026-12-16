//@ pragma DefaultEnv QS_NO_RELOAD_POPUP=1
//@ pragma DefaultEnv QS_DROP_EXPENSIVE_FONTS=1
//@ pragma DefaultEnv QSG_RENDER_LOOP=threaded

import "modules/greeter"
import QtQuick
import Quickshell

// Caelestia-styled greetd greeter.
// Env:
//   CAELESTIA_GREETER_USER     user preselected on first boot (later: last user to log in)
//   CAELESTIA_GREETER_MONITOR  monitor that shows the login box (default: first screen)
//   CAELESTIA_GREETER_SESSION  fallback session command, space separated (default: start-hyprland);
//                              used when no session .desktop files are found, and to preselect
//                              the matching session until one has been used
//   CAELESTIA_GREETER_SESSIONS_DIR  colon-separated dirs with session .desktop files
//                              (default: /usr/local/share/wayland-sessions:/usr/share/wayland-sessions)
//   CAELESTIA_GREETER_POWER    0 hides the power buttons
//   CAELESTIA_GREETER_AVATAR_SHAPE  avatar shape name(s), see local.lua.example
// (Set these in /etc/caelestia-greeter/local.lua.)
ShellRoot {
    id: root

    // Falls back to the first screen if the configured monitor isn't connected
    readonly property string wanted: Quickshell.env("CAELESTIA_GREETER_MONITOR") ?? ""
    readonly property string monitor: Quickshell.screens.some(s => s.name === wanted) ? wanted : ""

    settings.watchFiles: false

    // Caelestia's bundled UI font (the lock widgets measure text with it). Loaded the same way
    // as in caelestia-shell's own shell.qml; older releases used a GSFLoader component for this.
    FontLoader {
        source: Quickshell.shellPath("assets/google-sans-flex/GoogleSansFlex-VariableFont_GRAD,ROND,opsz,slnt,wdth,wght.ttf")
    }

    GreetAuth {
        id: auth

        defaultUser: Quickshell.env("CAELESTIA_GREETER_USER") ?? ""
        sessionCommand: (Quickshell.env("CAELESTIA_GREETER_SESSION") || "start-hyprland").split(" ")
    }

    Variants {
        model: Quickshell.screens

        GreeterSurface {
            required property ShellScreen modelData

            screen: modelData
            pam: auth
            primary: root.monitor ? modelData.name === root.monitor : modelData === Quickshell.screens[0]
        }
    }
}
