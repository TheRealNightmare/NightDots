-- Window and layer rules.

-- Ignore apps that try to maximize themselves.
hl.window_rule({ name = "suppress-maximize", match = { class = ".*" }, suppress_event = "maximize" })

-- Small utility windows float.
local floaters = {
    "^(pavucontrol|org.pulseaudio.pavucontrol)$",
    "^(blueman-manager)$",
    "^(nm-connection-editor)$",
    "^(org.gnome.Calculator)$",
    "^(xdg-desktop-portal-gtk)$",
}
for i, class in ipairs(floaters) do
    hl.window_rule({ name = "float-" .. i, match = { class = class }, float = true })
end

hl.window_rule({ name = "float-pip", match = { title = "^(Picture-in-Picture)$" }, float = true })

-- Blur behind the AGS bar and the launcher.
hl.layer_rule({ name = "blur-ags-bar", match = { namespace = "^(bar)$" }, blur = true })
hl.layer_rule({ name = "blur-rofi",    match = { namespace = "^(rofi)$" }, blur = true })
