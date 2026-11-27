-- Programs started once when Hyprland launches.
hl.on("hyprland.start", function()
    hl.exec_cmd("swaybg -m fill -i ~/.local/share/wallpapers/nightdots-default.png")
    hl.exec_cmd("ags run")                          -- top bar
    hl.exec_cmd("mako")                             -- notifications (temporary, AGS later)
    hl.exec_cmd("hypridle")                         -- lock / suspend on idle
    hl.exec_cmd("systemctl --user start hyprpolkitagent")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
end)
