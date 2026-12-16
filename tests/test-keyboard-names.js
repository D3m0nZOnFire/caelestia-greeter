// parseKeymaps() in KeyboardLayout.qml: xkb description -> layout code. Pulled out of the QML
// between its markers; also run against the real base.lst when this machine has one.
const fs = require("fs");
const path = require("path");

const qml = fs.readFileSync(path.join(__dirname, "..", "modules", "greeter", "KeyboardLayout.qml"), "utf8");
const m = qml.match(/\/\/ <parseKeymaps>\n([\s\S]*?)\/\/ <\/parseKeymaps>/);
if (!m) {
    console.log("  FAIL could not find the <parseKeymaps> markers in KeyboardLayout.qml");
    process.exit(1);
}
const parse = new Function(m[1].replace(/^\s*function parseKeymaps/, "function parseKeymaps") + "\nreturn parseKeymaps;")();

let failed = 0;
function check(label, got, want) {
    const ok = got === want;
    console.log(`  ${ok ? "ok  " : "FAIL"} ${label}`);
    if (!ok) {
        console.log(`       expected: ${want}`);
        console.log(`       actual:   ${got}`);
        failed++;
    }
}

const sample = `! model
  pc104           Generic 104-key PC

! layout
  us              English (US)
  my              Malay (Jawi, Arabic Keyboard)
  gb              English (UK)

! variant
  jawi            my: Malay (Jawi, Phonetic)
  intl            us: English (US, intl., with dead keys)
  mal             in: Malayalam
  dvorak          us: English (Dvorak)

! option
  grp             Switching to another layout
`;
const t = parse(sample);
check("a simple layout", t["English (US)"], "us");
check("a description with a comma (the case Caelestia's own table misses)", t["Malay (Jawi, Arabic Keyboard)"], "my");
check("a variant maps to its layout", t["English (Dvorak)"], "us");
check("a variant with commas", t["Malay (Jawi, Phonetic)"], "my");
check("options are not read", t["Switching to another layout"], undefined);
check("models are not read", t["Generic 104-key PC"], undefined);
check("an unknown name is absent", t["Klingon"], undefined);
check("empty input gives an empty table", JSON.stringify(parse("")), "{}");

const real = "/usr/share/X11/xkb/rules/base.lst";
if (fs.existsSync(real)) {
    const r = parse(fs.readFileSync(real, "utf8"));
    check("real base.lst: English (US)", r["English (US)"], "us");
    check("real base.lst: Malay (Jawi, Arabic Keyboard)", r["Malay (Jawi, Arabic Keyboard)"], "my");
    check("real base.lst is well populated", Object.keys(r).length > 500, true);
}
process.exit(failed ? 1 : 0);
