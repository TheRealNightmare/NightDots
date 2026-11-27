-- Programs started once when Hyprland launches.
hl.on("hyprland.start", function()
    hl.exec_cmd("nightdots-monitors")                       -- best resolution / refresh / scale
    hl.exec_cmd("awww-daemon")
    -- pick the performance tier for this hardware first, then the (live) wallpaper
    hl.exec_cmd("nightdots-perf apply --quiet --force; sleep 0.3; nightdots-wall restore")
    hl.exec_cmd("sleep 0.5 && nightdots-ags start")         -- bar, launcher, notifications, panels
    hl.exec_cmd("hypridle")                                 -- lock / suspend on idle
    hl.exec_cmd("hyprsunset")                               -- night light (controlled by the daemon)
    hl.exec_cmd("nightdots-daemon")                         -- auto perf mode + night light schedule
    hl.exec_cmd("systemctl --user start hyprpolkitagent")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
end)
