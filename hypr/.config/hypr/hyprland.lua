-- ─────────────────────────────────────────────────────────────
--  NightDots — Hyprland config (Lua, Hyprland 0.55+)
--  Everything is split into modules/ so each file stays small.
-- ─────────────────────────────────────────────────────────────

require("modules/env")
require("modules/look")
require("modules/input")
require("modules/rules")
require("modules/keybinds")
require("modules/autostart")

-- Machine-specific files, loaded last so they can override anything above.
-- install.sh creates two symlinks:
--   gpu.lua  -> gpu/<nvidia|hybrid|generic>.lua   (driver env vars)
--   host.lua -> hosts/<desktop|laptop|vm>.lua     (monitors, scaling)
pcall(require, "gpu")
local ok = pcall(require, "host")
if not ok then
    hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
end
