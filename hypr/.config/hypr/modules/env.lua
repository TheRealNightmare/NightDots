-- Environment variables shared by every machine.
-- GPU-specific variables (NVIDIA etc.) live in gpu/<name>.lua.

-- Make ~/.local/bin (nightdots-theme etc.) visible to keybinds and AGS
local home = os.getenv("HOME") or ""
hl.env("PATH", home .. "/.local/bin:" .. (os.getenv("PATH") or "/usr/local/bin:/usr/bin"))
hl.env("XCURSOR_THEME", "Adwaita")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("GDK_BACKEND", "wayland,x11")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
hl.env("MOZ_ENABLE_WAYLAND", "1")

-- X11 apps under XWayland: render at native resolution instead of being
-- upscaled (avoids blurry text on scaled screens).
require("modules/safe").config({ xwayland = { force_zero_scaling = true } })
