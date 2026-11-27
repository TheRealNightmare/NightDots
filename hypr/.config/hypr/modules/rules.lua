local safe = require("modules/safe")

-- Window and layer rules.

-- Ignore apps that try to maximize themselves.
safe.call(hl.window_rule, { name = "suppress-maximize", match = { class = ".*" }, suppress_event = "maximize" })

-- Small utility windows float.
local floaters = {
    "^(pavucontrol|org.pulseaudio.pavucontrol)$",
    "^(blueman-manager)$",
    "^(nm-connection-editor)$",
    "^(org.gnome.Calculator)$",
    "^(xdg-desktop-portal-gtk)$",
}
for i, class in ipairs(floaters) do
    safe.call(hl.window_rule, { name = "float-" .. i, match = { class = class }, float = true })
end

safe.call(hl.window_rule, { name = "float-pip", match = { title = "^(Picture-in-Picture)$" }, float = true })

-- Blur behind every AGS window.
local ags_layers = { "bar", "launcher", "notifications", "quicksettings", "overview",
                     "cheatsheet", "emoji", "clipboard", "wallpapers", "osd" }
for _, ns in ipairs(ags_layers) do
    safe.call(hl.layer_rule, { name = "blur-" .. ns, match = { namespace = "^(" .. ns .. ")$" }, blur = true })
end

-- Video wallpaper (mpvpaper) and games: never steal focus, no animation on the wallpaper layer
safe.call(hl.layer_rule, { name = "wallpaper-no-anim", match = { namespace = "^(mpvpaper|awww-daemon.*)$" }, no_anim = true })
safe.call(hl.window_rule, { name = "games-immediate", match = { class = "^(steam_app_.*|gamescope)$" }, immediate = true })
