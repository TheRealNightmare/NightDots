-- Apply settings without letting one unknown/renamed option break the rest
-- of the config (Hyprland options change between releases).
--   local safe = require("modules/safe")
--   safe.config({ general = {...}, decoration = {...} })   -- each section applied on its own
--   safe.call(hl.window_rule, { ... })
local M = {}

local function report(what, err)
    print("[nightdots] skipped " .. what .. ": " .. tostring(err))
end

function M.config(tbl)
    for section, values in pairs(tbl) do
        local ok, err = pcall(hl.config, { [section] = values })
        if not ok then report("config section '" .. section .. "'", err) end
    end
end

function M.call(fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then report("call", err) end
    return ok
end

return M
