-- ─────────────────────────────────────────────────────────────
--  NightDots — Hyprland config (Lua, Hyprland 0.55+)
--  Everything is split into modules/ so each file stays small.
-- ─────────────────────────────────────────────────────────────
local home = os.getenv("HOME") or ""

-- Every monitor starts on its preferred mode with automatic scale, so any
-- screen works immediately. nightdots-monitors then refines each one.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

require("modules/env")
require("modules/look")
require("modules/input")
require("modules/rules")
require("modules/keybinds")
require("modules/autostart")

-- Machine-specific files, loaded last so they can override anything above.
-- install.sh creates two symlinks:
--   gpu.lua  -> gpu/<nvidia|hybrid|generic>.lua   (driver env vars)
--   host.lua -> hosts/<desktop|laptop|vm>.lua     (per-machine tweaks)
pcall(require, "gpu")
pcall(require, "host")

-- Best resolution / refresh / scale per connected monitor (nightdots-monitors)
pcall(dofile, home .. "/.config/nightdots/monitors.lua")

-- Your own monitor overrides, if any (not in git):
--   hl.monitor({ output = "DP-1", mode = "2560x1440@144", position = "0x0", scale = 1 })
pcall(dofile, home .. "/.config/hypr/monitors-local.lua")
