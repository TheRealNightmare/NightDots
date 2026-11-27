# NightDots

My Arch Linux + Hyprland rice: **Catppuccin Latte** (light) with a one-key switch to **Mocha** (dark), a full **AGS** shell, live **video wallpapers**, a custom **lock screen** and **login screen**, and Vim-style keybinds.
One repo, three machines: **desktop**, **laptop**, **VM**. The installer detects the machine type and GPU, installs the right drivers, and tunes effects to the hardware.

| Piece | Choice |
|---|---|
| Compositor | Hyprland 0.55+ (Lua config) |
| Shell UI | AGS v3 / Astal: bar, launcher, notifications, quick settings, OSD, overview, cheatsheet, emoji, clipboard, wallpaper picker |
| Terminal / shell | Kitty + zsh + starship |
| Wallpapers | awww (animated transitions) + mpvpaper (video), picker in AGS |
| Lock / idle | hyprlock (big clock, weather, now playing) + hypridle |
| Login | SDDM with a custom NightDots QML theme |
| Night light | hyprsunset, sunset → sunrise at your location |
| Screenshots / recording | grim + slurp + satty / gpu-screen-recorder (wf-recorder fallback) |
| Editor | Neovim (lazy.nvim, LSP via Mason) + VS Code |
| Browser | Brave |
| Theme | Catppuccin Latte (light) ↔ Mocha (dark), accent Mauve |

## Install

On a fresh Arch install (archinstall's minimal profile is fine), log in as your normal user:

```bash
sudo pacman -S --needed git
git clone https://github.com/TheRealNightmare/NightDots.git ~/NightDots
cd ~/NightDots
./install.sh
reboot
```

The installer:

1. Detects the machine: **vm** if virtualised, **laptop** if a battery exists, otherwise **desktop**.
2. Detects the GPU with `lspci`: **nvidia**, **hybrid** (integrated + NVIDIA), **amd**, **intel** or **none**, and installs matching drivers. For NVIDIA: `nvidia-open-dkms`, headers, `nvidia_drm modeset=1`, early KMS.
3. Installs packages from `packages/` and the AUR (sets up `paru` if needed).
4. Applies safe system tweaks: parallel pacman downloads, SSD TRIM timer, package-cache cleanup, power profiles.
5. Backs up existing configs to `~/.nightdots-backup/<date>/`, links everything into `~` with GNU Stow, and removes stale links.
6. Installs the login theme, sets zsh as your shell, and keeps your chosen theme, wallpaper and avatar.

```bash
./install.sh --host desktop --gpu nvidia   # override detection
./install.sh --no-packages                 # only re-link dotfiles
```

## Keybinds

`Super` is the main modifier. **`Super + /` shows all of these on screen**, read live from Hyprland.

| Keys | Action |
|---|---|
| `Super + T` / `Super + Return` | Kitty |
| `Super + B` / `C` / `E` | Brave / VS Code / Thunar |
| `Super + Space` | App launcher |
| `Super + A` | Quick settings + notification history |
| `Super + W` | Workspace overview (click or press 1–0) |
| `Super + /` | Keybind cheatsheet |
| `Super + .` | Emoji picker (types the emoji into the focused window) |
| `Super + Shift + V` | Clipboard history |
| `Super + Shift + W` | Wallpaper picker |
| `Super + Ctrl + W` | Random wallpaper |
| `Super + Shift + T` | Light ↔ dark theme |
| `Super + N` | Night light: auto → on → off |
| `Super + Shift + G` | Gaming mode on/off |
| `Super + Escape` | Lock screen |
| `Print` | Screenshot an area (saved + copied) |
| `Shift + Print` / `Alt + Print` | Screenshot the screen / the active window |
| `Ctrl + Print` | Screenshot an area and annotate it (satty) |
| `Super + Alt + R` | Record an area (press again to stop) |
| `Super + Alt + Shift + R` | Record the whole screen (press again to stop) |
| `Super + Q` | Close window |
| `Super + F` / `V` / `P` / `O` | Fullscreen / float / pseudo-tile / split direction |
| `Super + H/J/K/L` (or arrows) | Focus window |
| `Super + Shift + H/J/K/L` | Move window |
| `Super + R`, then `H/J/K/L` | Resize mode (`Esc` to leave) |
| `Super + 1…0` / `Super + Shift + 1…0` | Go to / move window to workspace |
| `Super + Tab` / `Shift + Tab` | Next / previous workspace |
| `Super + S` / `Super + Shift + S` | Scratchpad / send window to it |
| `Super + Shift + R` | Restart AGS |
| `Super + Shift + E` | Exit Hyprland |
| `Super + drag` | Move (left button) / resize (right button) |

Change apps at the top of `hypr/.config/hypr/modules/keybinds.lua`. Every bind has a description, which the cheatsheet shows.

## Wallpapers (static + live)

Put images (`png jpg webp gif`) or videos (`mp4 webm mkv mov`) in **`~/Pictures/Wallpapers`**. Then use the picker (`Super + Shift + W`) or:

```bash
nightdots-wall set ~/Pictures/Wallpapers/rain.mp4   # live wallpaper
nightdots-wall set ~/Pictures/Wallpapers/city.jpg   # image, animated "grow" transition
nightdots-wall random                               # Super+Ctrl+W
nightdots-wall default                              # theme default (follows light/dark)
```

- Video wallpapers play muted with hardware decoding. They **pause automatically** when a fullscreen window covers them, in battery-saver mode, and in gaming mode.
- A still frame of the current wallpaper is used for the lock screen and the login screen.
- Wallpapers stay out of git; only the two default stills ship with the repo.

## Lock screen and login screen

Both share one design: blurred wallpaper, time-of-day greeting, a big clock, date and weather (location detected automatically), your avatar, and a pill-shaped password field. The lock screen also shows what's playing (cover art + title), battery level and keyboard layout.

- **Avatar:** defaults to the NightDots moon. Use your own photo with `nightdots-avatar ~/photo.jpg`; it's cut into a circle and used everywhere, including the login screen. Run `nightdots-avatar default` to go back.
- **Preview the login screen** without logging out: `sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/nightdots`
- Light/dark mode and the wallpaper sync to the login screen automatically.

## Light / dark theme

```bash
nightdots-theme toggle     # or Super+Shift+T, or the sun/moon button in quick settings
nightdots-theme mocha      # dark
nightdots-theme latte      # light
```

Hyprland borders, the AGS shell, Kitty, tmux, hyprlock, the login screen, the default wallpaper and GTK apps switch right away. The starship prompt and Neovim pick it up in the next terminal you open.

## Performance modes

| Mode | What it does |
|---|---|
| **auto** (default) | `normal` on AC power, `saver` on battery; switches by itself |
| **normal** | Blur, shadows, animations, live wallpaper |
| **saver** | No blur/shadows/animations, video wallpaper paused, power-saver profile |
| **gaming** | Saver + no gaps or rounding, screen tearing allowed for games, performance profile |

Switch from quick settings (Performance tile), `Super + Shift + G` for gaming, or `nightdots-perf set <mode>`.

## Night light

`nightdots-nightlight` warms the screen (4500 K) from sunset to sunrise at your location (sun times from wttr.in, refreshed daily). Modes are **auto / on / off**: use `Super + N` or the quick-settings tile. Set `NIGHTDOTS_NIGHT_TEMP` to change the warmth.

## Layout

```
NightDots/
├── hypr/.config/hypr/
│   ├── hyprland.lua           # entry point
│   ├── modules/               # colors, state, env, look (perf-aware), input, rules, keybinds, autostart
│   ├── hosts/                 # desktop.lua, laptop.lua, vm.lua   (monitors, scaling)
│   ├── gpu/                   # nvidia.lua, hybrid.lua, generic.lua
│   ├── hyprlock.conf          # colours from themes/hyprlock-{latte,mocha}.conf
│   └── hypridle.conf
├── ags/.config/ags/           # app.ts, widget/*.tsx, lib/, data/emoji.tsv, style/ + latte/mocha.scss
├── scripts/.local/bin/        # nightdots-{theme,wall,avatar,lockinfo,perf,nightlight,daemon,shot,record,brightness}
├── kitty/  zsh/  starship/  tmux/  nvim/  wallpapers/
├── system/sddm/               # NightDots login theme (QML) + SDDM config, copied to /usr/share and /etc
├── packages/                  # pacman.txt, aur.txt, gpu-*.txt, vm.txt
└── install.sh
```

Each top-level folder is a Stow package that mirrors `~`. Your settings (theme, wallpaper, perf mode, night light) live in `~/.config/nightdots/`; generated files (stills, thumbnails, weather) in `~/.cache/nightdots/`.

## Testing in a VM (QEMU/KVM)

Use QEMU/KVM with virt-manager. VirtualBox's 3D support is too weak for Hyprland.

- Firmware **UEFI**, 4 vCPUs, 6 GB RAM, 60 GB qcow2 disk, Video **Virtio** with **3D acceleration**
- On an NVIDIA host, use Spice with GL off plus a separate `egl-headless` display on the NVIDIA render node (see the project notes)
- Take a snapshot after the base Arch install, then test `install.sh` against that clean snapshot

## Hybrid GPUs

On laptops with integrated + NVIDIA graphics, the desktop runs on the integrated GPU. Use `prime-run <app>` to run something on the NVIDIA card.
If an external monitor wired to the NVIDIA GPU stays black, set `AQ_DRM_DEVICES` in `hosts/laptop.lua` (see the Hyprland wiki, "Multi-GPU").

## Roadmap

- [x] AGS bar, launcher, notifications, quick settings
- [x] Light/dark theme switcher
- [x] Live video wallpapers + picker + animated transitions
- [x] Lock screen (clock, weather, now playing) and custom login theme
- [x] OSD, screenshots with annotation, screen recording
- [x] Performance modes (auto battery saver, gaming), night light
- [x] Workspace overview, keybind cheatsheet, emoji and clipboard pickers
