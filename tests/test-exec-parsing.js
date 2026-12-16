// splitExec() in GreetAuth.qml: Desktop Entry Exec parsing.
// The function is pulled out of the QML file between its marker comments, so this tests the
// code that actually ships.
const fs = require("fs");
const path = require("path");

const qml = fs.readFileSync(path.join(__dirname, "..", "modules", "greeter", "GreetAuth.qml"), "utf8");
const m = qml.match(/\/\/ <splitExec>\n([\s\S]*?)\/\/ <\/splitExec>/);
if (!m) {
    console.log("  FAIL could not find the <splitExec> markers in GreetAuth.qml");
    process.exit(1);
}
const splitExec = new Function(m[1] + "\nreturn splitExec;")();

const cases = [
    ["start-hyprland", ["start-hyprland"]],
    ["sway --unsupported-gpu %u", ["sway", "--unsupported-gpu"]],
    ['sh -c "echo hi there"', ["sh", "-c", "echo hi there"]],
    ['"/opt/my apps/session" --flag', ["/opt/my apps/session", "--flag"]],
    ['sh -c "echo \\"quoted\\" \\$HOME"', ["sh", "-c", 'echo "quoted" $HOME']],
    ["env FOO=bar  dbus-run-session   startplasma-wayland", ["env", "FOO=bar", "dbus-run-session", "startplasma-wayland"]],
    ["foo 100%% %f bar", ["foo", "100%", "bar"]],
    ["foo %U", ["foo"]],
    ['foo "" bar', ["foo", "bar"]],
    ["  leading and trailing  ", ["leading", "and", "trailing"]],
    ["a\tb", ["a", "b"]],
    ["x%", ["x"]],
    ["", []],
];

let failed = 0;
for (const [input, want] of cases) {
    const got = splitExec(input);
    const ok = JSON.stringify(got) === JSON.stringify(want);
    console.log(`  ${ok ? "ok  " : "FAIL"} ${JSON.stringify(input)}`);
    if (!ok) {
        console.log(`       expected: ${JSON.stringify(want)}`);
        console.log(`       actual:   ${JSON.stringify(got)}`);
        failed++;
    }
}
if (failed) {
    console.log(`  ${failed} check(s) failed`);
    process.exit(1);
}
