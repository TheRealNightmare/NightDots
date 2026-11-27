-- Read small state files written by the nightdots-* scripts
-- (~/.config/nightdots/<name>), e.g. theme, perf-active.
local M = {}

function M.read(name, default)
    local f = io.open((os.getenv("HOME") or "") .. "/.config/nightdots/" .. name, "r")
    if not f then return default end
    local v = (f:read("*l") or ""):match("^%s*(%S+)")
    f:close()
    return v or default
end

return M
