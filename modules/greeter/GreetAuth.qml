pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd
import Quickshell.Services.Pam
import qs.modules.lock

// Drop-in replacement for modules/lock/Pam.qml, so the lock screen's center widgets
// (PasswordInput, InputField, StateMessage) work unchanged.
// Uses greetd when GREETD_SOCK is set; otherwise falls back to a plain PAM check
// against the current user so the greeter can be previewed inside a normal session.
Scope {
    id: root

    required property list<string> sessionCommand
    // Preselected when no previous login is remembered
    property string defaultUser

    readonly property bool testMode: !Greetd.available

    // Login-capable accounts from /etc/passwd: [{ name, fullName }]
    property var users: []
    property int userIndex: 0
    readonly property var currentUser: users[userIndex] ?? null
    readonly property string user: currentUser?.name ?? ""
    property string lastUser

    function selectUser(offset: int): void {
        if (users.length < 2 || passwd.active || succeeded)
            return;
        userIndex = (userIndex + offset + users.length) % users.length;
        buffer = "";
        passwd.message = "";
        state = Pam.None;
        // Each user gets their own last session back
        pickInitialSession();
    }

    function pickInitialUser(): void {
        for (const name of [lastUser, defaultUser]) {
            const i = users.findIndex(u => u.name === name);
            if (i >= 0) {
                userIndex = i;
                pickInitialSession();
                return;
            }
        }
        userIndex = 0;
        pickInitialSession();
    }

    // Wayland sessions from .desktop files: [{ id, name, command }].
    // When none are found, sessionCommand (CAELESTIA_GREETER_SESSION) is launched as before.
    property var sessions: []
    property int sessionIndex: 0
    readonly property var currentSession: sessions[sessionIndex] ?? null
    readonly property var launchCommand: currentSession?.command ?? sessionCommand
    // Last session used by each user: { user: sessionId }
    property var lastSessions: ({})

    // Colon-separated, earlier directories win when two files share a name
    readonly property var sessionDirs: (Quickshell.env("CAELESTIA_GREETER_SESSIONS_DIR") || "/usr/local/share/wayland-sessions:/usr/share/wayland-sessions").split(":").filter(d => d)

    // Splits a .desktop Exec line into arguments the way the Desktop Entry spec describes:
    // arguments are separated by spaces, double quotes group words (with \" \` \$ \\ as escapes
    // inside them), %% is a literal % and any other %x field code (%u, %f, ...) is dropped.
    // <splitExec>
    function splitExec(exec) {
        const args = [];
        let cur = "";
        let inQuote = false;
        const push = () => {
            if (cur !== "")
                args.push(cur);
            cur = "";
        };
        for (let i = 0; i < exec.length; i++) {
            const c = exec[i];
            if (inQuote) {
                if (c === "\\" && i + 1 < exec.length && "\"`$\\".indexOf(exec[i + 1]) >= 0)
                    cur += exec[++i];
                else if (c === "\"")
                    inQuote = false;
                else
                    cur += c;
            } else if (c === "\"") {
                inQuote = true;
            } else if (c === " " || c === "\t") {
                push();
            } else if (c === "%") {
                if (exec[i + 1] === "%")
                    cur += "%";
                if (i + 1 < exec.length)
                    i++;
            } else {
                cur += c;
            }
        }
        push();
        return args;
    }
    // </splitExec>

    // Parses the output of scan-sessions.sh (see that file for the format)
    function parseSessions(output: string): void {
        const rows = output.split("\n").map(l => l.split("\t")).filter(f => f.length >= 3);
        const skipped = rows.filter(f => f[0] === "!").map(f => `${f[2]} (${splitExec(f.slice(3).join("\t"))[0]})`);
        const all = rows.filter(f => f[0] !== "!").map(f => ({
                    id: f[0].split("/").pop().replace(/\.desktop$/, ""),
                    name: f[1],
                    command: splitExec(f.slice(2).join("\t"))
                })).filter(s => s.name && s.command[0]);
        sessions = all.filter((s, i) => all.findIndex(o => o.id === s.id) === i);
        // One line, kept in greeter.log: the first thing to check when a session is missing
        console.info(`[greeter] sessions: ${sessions.map(s => s.name).join(", ") || "none"}` + (skipped.length ? ` (not installed: ${skipped.join(", ")})` : ""));
        pickInitialSession();
    }

    function selectSession(offset: int): void {
        if (sessions.length < 2 || passwd.active || succeeded)
            return;
        sessionIndex = (sessionIndex + offset + sessions.length) % sessions.length;
    }

    // The current user's last session, else the one matching CAELESTIA_GREETER_SESSION, else the first
    function pickInitialSession(): void {
        const configured = sessionCommand[0] ?? "";
        const last = lastSessions[user];
        for (const match of [s => s.id === last, s => s.command[0] === configured]) {
            const i = sessions.findIndex(match);
            if (i >= 0) {
                sessionIndex = i;
                return;
            }
        }
        sessionIndex = 0;
    }

    readonly property QtObject passwd: QtObject {
        property bool active
        property string message
        function start(): void {
            root.start();
        }
    }
    // Fingerprint and face unlock are not supported in the greeter; stubs keep the shared UI happy.
    // caelestia-shell 2.6 renamed howdy to face and added errorMessage / passwordErrorMessage.
    readonly property QtObject fprint: QtObject {
        property bool available
        property bool active
        property bool canAttempt
        property int state
        property int tries
        property string message
        property string errorMessage
    }
    readonly property QtObject face: QtObject {
        property bool available
        property bool active
        property bool canAttempt
        property int state
        property int tries
        property string message
        property string errorMessage
    }

    property string lockMessage
    property string passwordErrorMessage
    property int state
    property string buffer
    property bool succeeded

    signal flashMsg
    signal success

    function handleKey(event: KeyEvent): void {
        if (passwd.active || succeeded)
            return;

        if (event.key === Qt.Key_Left || event.key === Qt.Key_Right) {
            selectUser(event.key === Qt.Key_Left ? -1 : 1);
        } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Down) {
            selectSession(event.key === Qt.Key_Up ? -1 : 1);
        } else if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return) {
            start();
        } else if (event.key === Qt.Key_Backspace) {
            if (event.modifiers & Qt.ControlModifier)
                buffer = "";
            else
                buffer = buffer.slice(0, -1);
        } else if (/^[^\x00-\x1F\x7F-\x9F]+$/.test(event.text)) {
            buffer += event.text;
        }
    }

    function start(): void {
        if (passwd.active || succeeded || !user)
            return;

        passwd.active = true;
        passwd.message = "";
        if (testMode)
            testPam.start();
        else
            Greetd.createSession(user);
    }

    function fail(res: int, message: string): void {
        passwd.active = false;
        passwd.message = message;
        passwordErrorMessage = message;
        buffer = "";
        state = res;
        flashMsg();
        stateReset.restart();
    }

    // Power actions (poweroff, reboot, suspend) for the buttons on the login screen. In preview
    // mode (no greetd) they only log, so trying the greeter in your own session can't shut it down.
    property string powerError

    function power(action: string): void {
        if (passwd.active || succeeded)
            return;
        if (testMode) {
            console.info(`[greeter] test mode: would run systemctl ${action}`);
            return;
        }
        powerError = "";
        powerProc.command = ["systemctl", action];
        powerProc.running = true;
    }

    Process {
        id: powerProc

        onExited: exitCode => {
            if (exitCode !== 0) {
                console.warn(`[greeter] systemctl ${command[1]} failed with exit code ${exitCode}`);
                root.powerError = qsTr("Not allowed to %1 from the login screen").arg(command[1]);
                powerErrorTimer.restart();
            }
        }
    }

    Timer {
        id: powerErrorTimer

        interval: 6000
        onTriggered: root.powerError = ""
    }

    // Called by the surface once the exit animation is done
    function launch(): void {
        lastUserFile.setText(user);
        if (currentSession) {
            const next = Object.assign({}, lastSessions);
            next[user] = currentSession.id;
            lastSessions = next;
            lastSessionFile.setText(Object.keys(next).map(u => `${u}\t${next[u]}`).join("\n") + "\n");
        }
        if (testMode) {
            console.info(`[greeter] test mode: would launch ${JSON.stringify(launchCommand)} as ${user}`);
            Qt.quit();
        } else {
            // session-launch.sh keeps the session's console output (Hyprland's logo and log lines)
            // off the screen; it runs the command unchanged otherwise
            loginMarker.setText(user);
            Greetd.launch([Quickshell.shellPath("session-launch.sh")].concat(launchCommand));
        }
    }

    Connections {
        function onAuthMessage(message: string, error: bool, responseRequired: bool, echoResponse: bool): void {
            if (responseRequired) {
                Greetd.respond(root.buffer);
                root.buffer = "";
            } else if (error) {
                root.passwd.message = message;
            }
        }

        function onAuthFailure(message: string): void {
            root.fail(Pam.Failed, message);
        }

        function onError(error: string): void {
            console.warn(`[greeter] greetd error: ${error}`);
            Greetd.cancelSession();
            root.fail(Pam.Error, error);
        }

        function onReadyToLaunch(): void {
            root.succeeded = true;
            root.passwd.active = false;
            root.success();
        }

        target: root.testMode ? null : Greetd
    }

    FileView {
        // CAELESTIA_GREETER_PASSWD is only for previewing with fake accounts
        path: Quickshell.env("CAELESTIA_GREETER_PASSWD") || "/etc/passwd"
        blockLoading: true
        onLoaded: {
            const nologin = /(nologin|false)$/;
            root.users = text().split("\n").map(l => l.split(":")).filter(f => {
                const uid = parseInt(f[2]);
                return f.length >= 7 && uid >= 1000 && uid < 60000 && !nologin.test(f[6]);
            }).map(f => ({
                        name: f[0],
                        fullName: f[4].split(",")[0] || f[0]
                    }));
            root.pickInitialUser();
        }
    }

    // Tells greetd's session wrapper (greeter-session.sh) that a login happened, so it does not
    // fall back to the text login when the greeter exits
    FileView {
        id: loginMarker

        path: `${Quickshell.env("XDG_CACHE_HOME") || "/var/cache/caelestia-greeter"}/login-ok`
        blockWrites: true
        printErrors: false
    }

    // Remembers who logged in last; lives in the greeter's writable cache dir
    FileView {
        id: lastUserFile

        path: `${Quickshell.env("XDG_CACHE_HOME") || "/var/cache/caelestia-greeter"}/last-user`
        blockLoading: true
        blockWrites: true
        printErrors: false
        onLoaded: {
            root.lastUser = text().trim();
            root.pickInitialUser();
        }
    }

    // Remembers the last session each user picked, one "<user>\t<session id>" per line;
    // same cache dir as last-user
    FileView {
        id: lastSessionFile

        path: `${Quickshell.env("XDG_CACHE_HOME") || "/var/cache/caelestia-greeter"}/last-session`
        blockLoading: true
        blockWrites: true
        printErrors: false
        onLoaded: {
            const map = {};
            for (const line of text().split("\n")) {
                const [name, id] = line.split("\t");
                if (name && id)
                    map[name] = id.trim();
            }
            root.lastSessions = map;
            root.pickInitialSession();
        }
    }

    Process {
        running: true
        command: ["sh", Quickshell.shellPath("scan-sessions.sh")].concat(root.sessionDirs)

        stdout: StdioCollector {
            onStreamFinished: root.parseSessions(text)
        }
    }

    PamContext {
        id: testPam

        user: root.user
        config: "passwd"
        configDirectory: Quickshell.shellPath("assets/pam.d")

        onResponseRequiredChanged: {
            if (!responseRequired)
                return;
            respond(root.buffer);
            root.buffer = "";
        }

        onCompleted: res => {
            if (res === PamResult.Success) {
                root.succeeded = true;
                root.passwd.active = false;
                root.success();
            } else {
                root.fail(res === PamResult.MaxTries ? Pam.MaxTries : res === PamResult.Error ? Pam.Error : Pam.Failed, "");
            }
        }
    }

    Timer {
        id: stateReset

        interval: 4000
        onTriggered: {
            if (root.state !== Pam.MaxTries)
                root.state = Pam.None;
        }
    }
}
