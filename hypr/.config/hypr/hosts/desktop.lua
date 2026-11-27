-- Host: desktop PC.
-- "highrr" picks the highest refresh rate your monitor supports.
-- For a fixed mode run `hyprctl monitors`, then e.g.:
--   hl.monitor({ output = "DP-1", mode = "2560x1440@165", position = "0x0", scale = 1 })
hl.monitor({ output = "", mode = "highrr", position = "auto", scale = 1 })
