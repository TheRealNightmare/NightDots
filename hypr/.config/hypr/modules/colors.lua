-- Catppuccin palettes. The active one comes from ~/.config/nightdots/theme
-- ("latte" or "mocha"), written by `nightdots-theme`.
local palettes = {
    latte = {
        rosewater = "dc8a78", flamingo = "dd7878", pink = "ea76cb", mauve = "8839ef",
        red = "d20f39", maroon = "e64553", peach = "fe640b", yellow = "df8e1d",
        green = "40a02b", teal = "179299", sky = "04a5e5", sapphire = "209fb5",
        blue = "1e66f5", lavender = "7287fd",
        text = "4c4f69", subtext1 = "5c5f77", subtext0 = "6c6f85",
        overlay2 = "7c7f93", overlay1 = "8c8fa1", overlay0 = "9ca0b0",
        surface2 = "acb0be", surface1 = "bcc0cc", surface0 = "ccd0da",
        base = "eff1f5", mantle = "e6e9ef", crust = "dce0e8",
    },
    mocha = {
        rosewater = "f5e0dc", flamingo = "f2cdcd", pink = "f5c2e7", mauve = "cba6f7",
        red = "f38ba8", maroon = "eba0ac", peach = "fab387", yellow = "f9e2af",
        green = "a6e3a1", teal = "94e2d5", sky = "89dceb", sapphire = "74c7ec",
        blue = "89b4fa", lavender = "b4befe",
        text = "cdd6f4", subtext1 = "bac2de", subtext0 = "a6adc8",
        overlay2 = "9399b2", overlay1 = "7f849c", overlay0 = "6c7086",
        surface2 = "585b70", surface1 = "45475a", surface0 = "313244",
        base = "1e1e2e", mantle = "181825", crust = "11111b",
    },
}

local function current_theme()
    local f = io.open((os.getenv("HOME") or "") .. "/.config/nightdots/theme", "r")
    if not f then return "latte" end
    local name = (f:read("*l") or ""):match("^%s*(%a+)")
    f:close()
    return palettes[name] and name or "latte"
end

local c = {}
c.name = current_theme()
for k, v in pairs(palettes[c.name]) do c[k] = v end

c.dark    = c.name == "mocha"
c.accent  = c.mauve
c.accent2 = c.blue

-- rgba("8839ef", "ff") -> "rgba(8839efff)"
function c.rgba(hex, alpha)
    return "rgba(" .. hex .. (alpha or "ff") .. ")"
end

return c
