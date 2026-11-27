-- ─────────────────────────────────────────────────────────────
--  Keybinds — Super + HJKL for windows, Super + letter for apps.
--  Change the app variables below to swap programs.
-- ─────────────────────────────────────────────────────────────
local mod = "SUPER"

local terminal    = "kitty"
local browser     = "brave"
local editor      = "code"
local fileManager = "thunar"
local launcher    = "ags toggle launcher"
local lock        = "hyprlock"

local function bind(keys, action, opts)
    hl.bind(mod .. " + " .. keys, action, opts)
end
local exec = hl.dsp.exec_cmd

-- ── Apps ──────────────────────────────────────────────────────
bind("T",       exec(terminal))
bind("Return",  exec(terminal))
bind("B",       exec(browser))
bind("C",       exec(editor))
bind("E",       exec(fileManager))
bind("Space",   exec(launcher))
bind("Escape",  exec(lock))
bind("SHIFT + V", exec("cliphist list | rofi -dmenu -p clipboard | cliphist decode | wl-copy"))
bind("A",         exec("ags toggle quicksettings"))   -- quick settings + notifications
bind("SHIFT + T", exec("nightdots-theme toggle"))     -- light <-> dark
bind("SHIFT + R", exec("ags quit; ags run"))         -- restart AGS

-- Screenshots: Print = region to clipboard, Shift+Print = full screen to ~/Pictures
hl.bind("Print",         exec([[grim -g "$(slurp)" - | wl-copy]]))
hl.bind("SHIFT + Print", exec([[mkdir -p ~/Pictures/Screenshots && grim ~/Pictures/Screenshots/$(date +%F_%H-%M-%S).png]]))

-- ── Windows ───────────────────────────────────────────────────
bind("Q",          hl.dsp.window.close())
bind("F",          hl.dsp.window.fullscreen())
bind("V",          hl.dsp.window.float({ action = "toggle" }))
bind("P",          hl.dsp.window.pseudo())
bind("O",          hl.dsp.layout("togglesplit"))
bind("SHIFT + E",  hl.dsp.exit())

-- Vim-style focus / move (arrows work too)
local dirs = {
    H = "left", J = "down", K = "up", L = "right",
    left = "left", down = "down", up = "up", right = "right",
}
for key, dir in pairs(dirs) do
    bind(key,              hl.dsp.focus({ direction = dir }))
    bind("SHIFT + " .. key, hl.dsp.window.move({ direction = dir }))
end

-- Resize mode: Super+R, then HJKL/arrows, Esc or Enter to leave
bind("R", hl.dsp.submap("resize"))
hl.define_submap("resize", function()
    local step = 30
    local sizes = {
        H = { -step, 0 }, J = { 0, step }, K = { 0, -step }, L = { step, 0 },
        left = { -step, 0 }, down = { 0, step }, up = { 0, -step }, right = { step, 0 },
    }
    for key, d in pairs(sizes) do
        hl.bind(key, hl.dsp.window.resize({ x = d[1], y = d[2], relative = true }), { repeating = true })
    end
    hl.bind("Escape", hl.dsp.submap("reset"))
    hl.bind("Return", hl.dsp.submap("reset"))
end)

-- Mouse: Super + left-drag moves, Super + right-drag resizes
bind("mouse:272", hl.dsp.window.drag(),   { mouse = true })
bind("mouse:273", hl.dsp.window.resize(), { mouse = true })

-- ── Workspaces ────────────────────────────────────────────────
for i = 1, 10 do
    local key = i % 10
    bind(tostring(key),             hl.dsp.focus({ workspace = i }))
    bind("SHIFT + " .. key,         hl.dsp.window.move({ workspace = i }))
end
bind("Tab",         hl.dsp.focus({ workspace = "e+1" }))
bind("SHIFT + Tab", hl.dsp.focus({ workspace = "e-1" }))
bind("mouse_down",  hl.dsp.focus({ workspace = "e+1" }))
bind("mouse_up",    hl.dsp.focus({ workspace = "e-1" }))

-- Scratchpad
bind("S",         hl.dsp.workspace.toggle_special("scratch"))
bind("SHIFT + S", hl.dsp.window.move({ workspace = "special:scratch" }))

-- ── Media / hardware keys (work on the lock screen too) ──────
local media = { locked = true, repeating = true }
hl.bind("XF86AudioRaiseVolume",  exec("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), media)
hl.bind("XF86AudioLowerVolume",  exec("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      media)
hl.bind("XF86AudioMute",         exec("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true })
hl.bind("XF86AudioMicMute",      exec("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true })
hl.bind("XF86MonBrightnessUp",   exec("brightnessctl -e4 -n2 set 5%+"), media)
hl.bind("XF86MonBrightnessDown", exec("brightnessctl -e4 -n2 set 5%-"), media)
hl.bind("XF86AudioPlay",  exec("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause", exec("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioNext",  exec("playerctl next"),       { locked = true })
hl.bind("XF86AudioPrev",  exec("playerctl previous"),   { locked = true })
