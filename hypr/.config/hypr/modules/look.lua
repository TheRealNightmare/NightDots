-- Gaps, borders, blur, rounding and animations.
-- Effects scale with the performance mode written by `nightdots-perf`:
--   normal  everything on
--   saver   no blur / shadows / animations (battery)
--   gaming  saver + no gaps / rounding, tearing allowed
local c = require("modules/colors")
local perf = require("modules/state").read("perf-active", "normal")

local light  = perf ~= "normal"
local gaming = perf == "gaming"

hl.config({
    general = {
        gaps_in = gaming and 0 or 5,
        gaps_out = gaming and 0 or 12,
        border_size = gaming and 1 or 2,
        col = {
            active_border = { colors = { c.rgba(c.accent), c.rgba(c.accent2) }, angle = 45 },
            inactive_border = c.rgba(c.surface2, "aa"),
        },
        resize_on_border = true,
        allow_tearing = gaming,
        layout = "dwindle",
    },

    decoration = {
        rounding = gaming and 0 or 12,
        rounding_power = 2,
        active_opacity = 1.0,
        inactive_opacity = light and 1.0 or (c.dark and 0.94 or 0.96),
        shadow = {
            enabled = not light,
            range = 16,
            render_power = 3,
            color = c.dark and c.rgba(c.crust, "ee") or c.rgba(c.overlay0, "55"),
        },
        blur = {
            enabled = not light,
            size = 6,
            passes = 3,
            vibrancy = 0.17,
            new_optimizations = true,
            xray = false,
        },
    },

    animations = { enabled = not light },

    dwindle = { preserve_split = true },

    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo = true,
        vfr = true,                    -- don't redraw when nothing changes (saves power)
    },
})

-- Animation curves
hl.curve("smooth",  { type = "bezier", points = { {0.25, 1}, {0.5, 1} } })
hl.curve("snappy",  { type = "bezier", points = { {0.05, 0.9}, {0.1, 1.05} } })
hl.curve("linear",  { type = "bezier", points = { {0, 0}, {1, 1} } })
hl.curve("springy", { type = "spring", mass = 1, stiffness = 238.12, damping = 24.21 })

hl.animation({ leaf = "windowsIn",   enabled = true, speed = 4,  spring = "springy", style = "popin 85%" })
hl.animation({ leaf = "windowsOut",  enabled = true, speed = 3,  bezier = "smooth",  style = "popin 85%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 4,  spring = "springy" })
hl.animation({ leaf = "border",      enabled = true, speed = 6,  bezier = "smooth" })
hl.animation({ leaf = "fade",        enabled = true, speed = 4,  bezier = "smooth" })
hl.animation({ leaf = "layers",      enabled = true, speed = 3,  bezier = "snappy",  style = "slide" })
hl.animation({ leaf = "workspaces",  enabled = true, speed = 4,  bezier = "smooth",  style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 4, bezier = "smooth", style = "slidevert" })
