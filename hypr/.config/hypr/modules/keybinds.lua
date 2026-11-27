-- ─────────────────────────────────────────────────────────────
--  Keybinds — Super + HJKL for windows, Super + letter for apps.
--  Every bind has a description; Super+/ shows them all.
--  Change the app variables below to swap programs.
-- ─────────────────────────────────────────────────────────────
local mod = "SUPER"

local terminal    = "kitty"
local browser     = "brave"
local editor      = "code"
local fileManager = "thunar"

local exec = hl.dsp.exec_cmd

-- key(keys, description, action[, opts]) — keys without the Super prefix
local function key(keys, desc, action, opts)
    opts = opts or {}
    opts.description = desc
    hl.bind(keys, action, opts)
end
local function sup(keys, desc, action, opts)
    key(mod .. " + " .. keys, desc, action, opts)
end

-- ── Apps ──────────────────────────────────────────────────────
sup("T",            "Terminal",                 exec(terminal))
sup("Return",       "Terminal",                 exec(terminal))
sup("B",            "Browser",                  exec(browser))
sup("C",            "Code editor",              exec(editor))
sup("E",            "File manager",             exec(fileManager))

-- ── NightDots shell (AGS) ─────────────────────────────────────
sup("Space",        "App launcher",             exec("ags toggle launcher"))
sup("A",            "Quick settings",           exec("ags toggle quicksettings"))
sup("W",            "Workspace overview",       exec("ags toggle overview"))
sup("slash",        "Keybind cheatsheet",       exec("ags toggle cheatsheet"))
sup("period",       "Emoji picker",             exec("ags toggle emoji"))
sup("SHIFT + V",    "Clipboard history",        exec("ags toggle clipboard"))
sup("SHIFT + W",    "Wallpaper picker",         exec("ags toggle wallpapers"))
sup("CTRL + W",     "Random wallpaper",         exec("nightdots-wall random"))
sup("SHIFT + T",    "Light / dark theme",       exec("nightdots-theme toggle"))
sup("N",            "Night light: auto/on/off", exec("nightdots-nightlight cycle"))
sup("SHIFT + G",    "Gaming mode on/off",       exec("nightdots-perf gaming"))
sup("SHIFT + R",    "Restart AGS",              exec("nightdots-ags restart"))
sup("Escape",       "Lock screen",              exec("loginctl lock-session"))

-- ── Screenshots & recording ───────────────────────────────────
key("Print",            "Screenshot: area",         exec("nightdots-shot region"))
key("SHIFT + Print",    "Screenshot: screen",       exec("nightdots-shot full"))
key("ALT + Print",      "Screenshot: window",       exec("nightdots-shot window"))
key("CTRL + Print",     "Screenshot: area + edit",  exec("nightdots-shot edit"))
sup("ALT + R",          "Record area (again: stop)",   exec("nightdots-record region"))
sup("ALT + SHIFT + R",  "Record screen (again: stop)", exec("nightdots-record full"))

-- ── Windows ───────────────────────────────────────────────────
sup("Q",            "Close window",             hl.dsp.window.close())
sup("F",            "Fullscreen",               hl.dsp.window.fullscreen())
sup("V",            "Float / tile",             hl.dsp.window.float({ action = "toggle" }))
sup("P",            "Pseudo-tile",              hl.dsp.window.pseudo())
sup("O",            "Split direction",          hl.dsp.layout("togglesplit"))
sup("SHIFT + E",    "Exit Hyprland",            hl.dsp.exit())

-- Vim-style focus / move (arrows work too)
local dirs = {
    H = "left", J = "down", K = "up", L = "right",
    left = "left", down = "down", up = "up", right = "right",
}
for k, dir in pairs(dirs) do
    sup(k,               "Focus " .. dir, hl.dsp.focus({ direction = dir }))
    sup("SHIFT + " .. k, "Move " .. dir,  hl.dsp.window.move({ direction = dir }))
end

-- Resize mode: Super+R, then HJKL/arrows, Esc or Enter to leave
sup("R", "Resize mode (HJKL, Esc)", hl.dsp.submap("resize"))
hl.define_submap("resize", function()
    local step = 30
    local sizes = {
        H = { -step, 0 }, J = { 0, step }, K = { 0, -step }, L = { step, 0 },
        left = { -step, 0 }, down = { 0, step }, up = { 0, -step }, right = { step, 0 },
    }
    for k, d in pairs(sizes) do
        hl.bind(k, hl.dsp.window.resize({ x = d[1], y = d[2], relative = true }), { repeating = true })
    end
    hl.bind("Escape", hl.dsp.submap("reset"))
    hl.bind("Return", hl.dsp.submap("reset"))
end)

-- Mouse: Super + left-drag moves, Super + right-drag resizes
sup("mouse:272", "Drag to move",   hl.dsp.window.drag(),   { mouse = true })
sup("mouse:273", "Drag to resize", hl.dsp.window.resize(), { mouse = true })

-- ── Workspaces ────────────────────────────────────────────────
for i = 1, 10 do
    local k = tostring(i % 10)
    sup(k,               "Workspace " .. i,         hl.dsp.focus({ workspace = i }))
    sup("SHIFT + " .. k, "Move to workspace " .. i, hl.dsp.window.move({ workspace = i }))
end
sup("Tab",          "Next workspace",           hl.dsp.focus({ workspace = "e+1" }))
sup("SHIFT + Tab",  "Previous workspace",       hl.dsp.focus({ workspace = "e-1" }))
sup("mouse_down",   "Next workspace",           hl.dsp.focus({ workspace = "e+1" }))
sup("mouse_up",     "Previous workspace",       hl.dsp.focus({ workspace = "e-1" }))
sup("S",            "Scratchpad",               hl.dsp.workspace.toggle_special("scratch"))
sup("SHIFT + S",    "Send to scratchpad",       hl.dsp.window.move({ workspace = "special:scratch" }))

-- ── Media / hardware keys (work on the lock screen too) ──────
local function held() return { locked = true, repeating = true } end
key("XF86AudioRaiseVolume",  "Volume up",       exec("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), held())
key("XF86AudioLowerVolume",  "Volume down",     exec("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      held())
key("XF86AudioMute",         "Mute",            exec("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true })
key("XF86AudioMicMute",      "Mute microphone", exec("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true })
key("XF86MonBrightnessUp",   "Brightness up",   exec("nightdots-brightness up"),   held())
key("XF86MonBrightnessDown", "Brightness down", exec("nightdots-brightness down"), held())
key("XF86AudioPlay",  "Play / pause",   exec("playerctl play-pause"), { locked = true })
key("XF86AudioPause", "Play / pause",   exec("playerctl play-pause"), { locked = true })
key("XF86AudioNext",  "Next track",     exec("playerctl next"),       { locked = true })
key("XF86AudioPrev",  "Previous track", exec("playerctl previous"),   { locked = true })
