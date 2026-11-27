-- Keyboard, mouse and touchpad.
local safe = require("modules/safe")

safe.config({
    input = {
        kb_layout = "us",
        kb_variant = "",
        kb_options = "caps:escape", -- Caps Lock acts as Escape (handy in Neovim)
        follow_mouse = 1,
        sensitivity = 0,
        touchpad = {
            natural_scroll = true,
            disable_while_typing = true,
        },
    },
})
