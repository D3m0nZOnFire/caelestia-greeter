-- Minimal Hyprland session used by greetd to host the Caelestia greeter.
-- Monitors and the login user live in local.lua (see local.lua.example).

local dir   = os.getenv("CAELESTIA_GREETER_DIR") or "/etc/caelestia-greeter"
local home  = os.getenv("CAELESTIA_GREETER_HOME") or "/var/lib/caelestia-greeter-sync"
local cache = os.getenv("CAELESTIA_GREETER_CACHE") or "/var/cache/caelestia-greeter"

hl.env("QT_QPA_PLATFORM", "wayland")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("XCURSOR_SIZE", "24")
hl.env("CAELESTIA_GREETER_SESSION", "start-hyprland")

-- Machine-specific settings (monitors, user); may override the above
local ok, err = pcall(dofile, dir .. "/local.lua")
if not ok then print("caelestia-greeter: local.lua not loaded: " .. tostring(err)) end

-- Keyboard: local.lua can set greeter_keyboard = { layout = "us,my", variant = "", options = "grp:alt_shift_toggle" }
-- With several layouts the greeter shows the current one in the bottom-left corner.
local kb = type(greeter_keyboard) == "table" and greeter_keyboard or {}

hl.config({
    input = {
        kb_layout          = kb.layout or "us",
        kb_variant         = kb.variant or "",
        kb_options         = kb.options or "",
        numlock_by_default = true,
        repeat_delay       = 250,
        repeat_rate        = 35,
    },

    animations = {
        enabled = false,
    },

    misc = {
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        force_default_wallpaper  = 0,
        background_color         = "rgb(000000)",
    },
})

hl.on("hyprland.start", function()
    -- Quit the compositor once the greeter exits so greetd can start the session
    -- HOME points at the synced copy of the user's theme (see sync.sh)
    -- The greeter's output is also kept in <cache>/greeter.log: its runtime dir (and Quickshell's
    -- own log) is deleted as soon as it exits, so this is the only way to see why it quit.
    hl.exec_cmd("env -u XDG_STATE_HOME -u XDG_DATA_HOME -u XDG_CONFIG_HOME HOME=" .. home .. " XDG_CACHE_HOME=" .. cache .. " qs -p " .. dir .. "/shell.qml 2>&1 | tee " .. cache .. "/greeter.log; hyprctl dispatch 'hl.dsp.exit()'")
end)
