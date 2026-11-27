# NightDots

My Arch Linux + Hyprland rice: **Catppuccin Latte** (light) with a one-key switch to **Mocha** (dark), a full **AGS** shell, live **video wallpapers**, a custom **lock screen** and **login screen**, and Vim-style keybinds.
One repo for any machine: **desktop**, **laptop**, **VM**, one monitor or several. The installer detects the machine type and GPU and installs the right drivers. At login every monitor gets its best resolution, refresh rate and scale automatically.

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
| Fonts | Inter (interface) + JetBrains Mono Nerd (code, icons), Noto fallbacks incl. Bangla & emoji |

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
./install.sh --full                        # include heavy extras on low-RAM machines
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

## Monitors (automatic)

You don't configure monitors. At login, and whenever you plug in or remove one, `nightdots-monitors` picks for each screen:

- **Resolution:** its native (largest) mode
- **Refresh rate:** the highest available at that resolution (e.g. 165 Hz)
- **Scale:** from the panel's real size, snapped to a value Hyprland accepts cleanly (1, 1.25, 1.5, 1.6, 2…), so text is sharp and there are no "invalid scale" warnings

VMs and projectors without size information use their preferred mode at scale 1. The bar appears on every monitor, including ones plugged in later. Notifications and the volume pop-up appear on the monitor you're using.

To see what it chose: `nightdots-monitors --print`. To override it, put your own rules in `~/.config/hypr/monitors-local.lua` (loaded last, not in git):

```lua
hl.monitor({ output = "DP-1", mode = "2560x1440@144", position = "0x0", scale = 1 })
```

## Wallpapers (static + live)

NightDots ships its own **live wallpaper stack**: 11 original seamless loops at 1440p (about 1.5–3 MB each), all in Catppuccin colours.

| Dark (Mocha) | Light (Latte) |
|---|---|
| **Night sky**: twinkling stars, nebula, shooting star, moon *(dark default)* | **Waves**: silky lines over pastel glows *(light default)* |
| **Aurora** ribbons over stars | **Aurora** in pastels |
| **Lofi rain** over a night city with bokeh | **Blobs**: slow pastel gradients |
| **Particles** drifting upward | **Particles**, floating pastels |
| **Blobs**: slow gradients | **Sun**: minimal, breathing sun over still water |
| **Orbit**: minimal dot circling faint rings | |

They appear in the picker as "LIVE". Fresh installs start on the live default for your theme. Nothing rotates on its own; you choose.

Add your own: put images (`png jpg webp gif`) or videos (`mp4 webm mkv mov`) in **`~/Pictures/Wallpapers`**. Then use the picker (`Super + Shift + W`) or:

```bash
nightdots-wall set ~/Pictures/Wallpapers/rain.mp4   # live wallpaper
nightdots-wall set ~/Pictures/Wallpapers/city.jpg   # image, animated "grow" transition
nightdots-wall random                               # Super+Ctrl+W
nightdots-wall default                              # theme default (follows light/dark)
```

- Video wallpapers play muted with hardware decoding. They **pause automatically** when a fullscreen window covers them, in battery-saver mode, and in gaming mode.
- A still frame of the current wallpaper is used for the lock screen and the login screen.
- Your own wallpapers stay out of git; only the built-in stack ships with the repo.
- The loops are generated by `tools/livewalls/render.py`, so you can re-render them, change colours or length, or add styles:
  `python3 tools/livewalls/render.py --list` / `python3 tools/livewalls/render.py mocha-aurora out.mp4`

## Fonts

- **Inter** for all interface text: bar, panels, notifications, lock screen, login screen and GTK apps. Tabular numbers keep the clock and percentages from shifting.
- **JetBrains Mono Nerd Font** for the terminal, editor and keybind labels, plus all the icons.
- A system-wide fontconfig (`fonts/.config/fontconfig/fonts.conf`) makes every app follow this, with crisp rendering on any screen and Noto fallbacks for Bangla, CJK and colour emoji.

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

## Any hardware: dedicated GPU, integrated graphics, or none

`nightdots-hwinfo` detects what the machine has, and the performance tier follows it:

| Hardware | Examples | Default tier |
|---|---|---|
| Dedicated GPU | NVIDIA, Radeon RX, Intel Arc A/B | **normal** |
| Strong integrated graphics | Intel Iris Xe / Arc iGPU, Radeon 680M/780M/880M/890M | **normal** |
| Weaker integrated graphics | Intel UHD/HD (older), Radeon Vega 3/6/8 | **lite** |
| VM with 3D acceleration | virtio-gpu (virgl), VMware | **lite** |
| No GPU acceleration | old PCs, VMs without 3D | **ultralight** |
| Any of the above with ≤ 4 GB RAM | | at most **lite** |

| Tier | What it does |
|---|---|
| **auto** (default) | The tier from the table above, and `saver` on battery |
| **normal** | Blur, shadows, animations, live wallpaper |
| **lite** | One light blur pass, no shadows; animations and live wallpaper stay |
| **saver** | No blur/shadows/animations, video wallpaper paused, power-saver profile |
| **ultralight** | Saver + static wallpaper (video never starts) + CPU-friendly shell rendering |
| **gaming** | Saver + no gaps or rounding, screen tearing allowed for games, performance profile |

Override per machine from quick settings (Performance tile cycles auto → normal → lite → saver → ultralight → gaming), `Super + Shift + G` for gaming, or `nightdots-perf set <tier>`. Run `nightdots-hwinfo --summary` to see what was detected.

The installer also:
- picks the right **hardware video decoding** driver: `intel-media-driver` for Broadwell (2015) and newer Intel, `libva-intel-driver` for older Intel, Mesa for AMD, `libva-nvidia-driver` for NVIDIA;
- sets the **login screen** to Qt's CPU renderer when there's no GPU;
- on **≤ 4 GB RAM** enables compressed RAM swap (zram) with tuned kernel settings and skips VS Code (`--full` to include it);
- **skips packages that no longer exist** in the repos instead of failing;
- prints a **hardware summary** at the end.

## Night light

`nightdots-nightlight` warms the screen (4500 K) from sunset to sunrise at your location (sun times from wttr.in, refreshed daily). Modes are **auto / on / off**: use `Super + N` or the quick-settings tile. Set `NIGHTDOTS_NIGHT_TEMP` to change the warmth.

## Robustness

- Optional Hyprland settings go through `modules/safe.lua`. If a future Hyprland release renames an option, that one setting is skipped and noted in the Hyprland log; the rest of the config still loads.
- Brave, Chromium and VS Code run natively on Wayland (`~/.config/*-flags.conf`), and X11 apps render at native resolution, so nothing is blurry on scaled screens.
- The login screen centres on the primary monitor, gives every monitor its own background, and works with or without GPU effects.

## Layout

```
NightDots/
├── hypr/.config/hypr/
│   ├── hyprland.lua           # entry point
│   ├── modules/               # colors, state, safe, env, look (perf-aware), input, rules, keybinds, autostart
│   ├── hosts/                 # desktop.lua, laptop.lua, vm.lua   (per-machine tweaks)
│   ├── gpu/                   # nvidia.lua, hybrid.lua, generic.lua
│   ├── hyprlock.conf          # colours from themes/hyprlock-{latte,mocha}.conf
│   └── hypridle.conf
├── ags/.config/ags/           # app.ts, widget/*.tsx, lib/, data/emoji.tsv, style/ + latte/mocha.scss
├── scripts/.local/bin/        # nightdots-{hwinfo,monitors,perf,theme,wall,avatar,lockinfo,nightlight,daemon,ags,shot,record,brightness}
├── apps/.config/              # Wayland flags for Brave, Chromium, VS Code
├── kitty/  zsh/  starship/  tmux/  nvim/  fonts/
├── wallpapers/.local/share/wallpapers/   # default stills + live/*.mp4 stack
├── tools/livewalls/render.py  # generator for the live stack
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
