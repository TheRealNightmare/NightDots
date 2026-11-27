# NightDots

My Arch Linux + Hyprland rice: **Catppuccin Latte** (light) with a one-key switch to **Mocha** (dark), an **AGS** shell (bar, launcher, notifications, quick settings), **Kitty + zsh + starship**, and Vim-style keybinds.
One repo, three machines: **desktop**, **laptop**, **VM**. The installer detects the machine type and the GPU, then sets up drivers and per-machine config.

| Piece | Choice |
|---|---|
| Compositor | Hyprland 0.55+ (Lua config) |
| Bar | AGS v3 / Astal (TypeScript, GTK4) |
| Terminal / shell | Kitty + zsh + starship |
| Launcher | AGS (rofi kept for clipboard history) |
| Notifications | AGS popups (AstalNotifd) |
| Lock / idle | hyprlock + hypridle |
| Login | SDDM + Catppuccin Latte |
| Editor | Neovim (lazy.nvim, LSP via Mason) + VS Code |
| Browser | Brave |
| Quick settings | AGS panel: Wi-Fi, Bluetooth, DND, volume, mic, brightness, media, power, notification history |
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
2. Detects the GPU with `lspci`: **nvidia**, **hybrid** (integrated + NVIDIA), **amd**, **intel** or **none**.
3. Installs packages from `packages/`, the matching GPU drivers and the AUR packages (sets up `paru` if needed).
4. For NVIDIA: installs `nvidia-open-dkms` + headers, enables `nvidia_drm modeset=1`, adds early KMS to mkinitcpio and rebuilds the initramfs.
5. Backs up any existing configs to `~/.nightdots-backup/<date>/`, then links everything into `~` with GNU Stow.
6. Links `~/.config/hypr/host.lua` and `gpu.lua` to the right profile, sets zsh as your login shell, and sets up SDDM and the light GTK theme.

Override detection if needed:

```bash
./install.sh --host desktop --gpu nvidia
./install.sh --no-packages        # only re-link dotfiles
```

## Keybinds

`Super` is the main modifier.

| Keys | Action |
|---|---|
| `Super + T` / `Super + Return` | Kitty |
| `Super + B` | Brave |
| `Super + C` | VS Code |
| `Super + E` | Thunar |
| `Super + Space` | App launcher (type, `Enter` to launch, `Esc` to close) |
| `Super + A` | Quick settings + notification history |
| `Super + Shift + T` | Switch light ↔ dark theme |
| `Super + Escape` | Lock screen |
| `Super + Q` | Close window |
| `Super + F` | Fullscreen |
| `Super + V` | Toggle floating |
| `Super + O` | Toggle split direction |
| `Super + H/J/K/L` (or arrows) | Focus window |
| `Super + Shift + H/J/K/L` | Move window |
| `Super + R`, then `H/J/K/L` | Resize mode (`Esc` to leave) |
| `Super + 1…0` | Go to workspace |
| `Super + Shift + 1…0` | Move window to workspace |
| `Super + Tab` / `Shift + Tab` | Next / previous workspace |
| `Super + S` | Scratchpad |
| `Super + Shift + S` | Send window to scratchpad |
| `Super + Shift + V` | Clipboard history |
| `Super + Shift + R` | Restart AGS |
| `Super + Shift + E` | Exit Hyprland |
| `Print` | Screenshot a region to the clipboard |
| `Shift + Print` | Full screenshot to `~/Pictures/Screenshots` |
| `Super + drag` | Move (left button) / resize (right button) |

Change apps at the top of `hypr/.config/hypr/modules/keybinds.lua`.

## Layout

```
NightDots/
├── hypr/.config/hypr/
│   ├── hyprland.lua           # entry point, requires the modules below
│   ├── modules/               # colors, env, look, input, rules, keybinds, autostart
│   ├── hosts/                 # desktop.lua, laptop.lua, vm.lua   (monitors, scaling)
│   ├── gpu/                   # nvidia.lua, hybrid.lua, generic.lua (driver env vars)
│   ├── hyprlock.conf          # colours from themes/hyprlock-{latte,mocha}.conf
│   └── hypridle.conf
├── ags/.config/ags/           # app.ts, widget/*.tsx, style/_main.scss + latte.scss / mocha.scss
├── kitty/  zsh/  starship/  tmux/  nvim/  rofi/  wallpapers/
├── scripts/.local/bin/        # nightdots-theme
├── system/sddm/               # copied to /etc, not stowed
├── packages/                  # pacman.txt, aur.txt, gpu-*.txt, vm.txt
└── install.sh
```

Each top-level folder is a Stow package that mirrors `~`, so `kitty/.config/kitty/kitty.conf` becomes `~/.config/kitty/kitty.conf`. After you edit a file in the repo the change is live, because `~` only holds symlinks.

## Light / dark theme

```bash
nightdots-theme toggle     # or Super+Shift+T, or the sun/moon button in quick settings
nightdots-theme mocha      # dark
nightdots-theme latte      # light
```

The choice is saved in `~/.config/nightdots/theme` and every app reads it: Hyprland borders, the AGS shell, Kitty, tmux, rofi, hyprlock, the wallpaper and GTK apps switch right away. The starship prompt and Neovim pick it up in the next terminal you open.

## Testing in a VM (QEMU/KVM)

Use QEMU/KVM with virt-manager. VirtualBox's 3D support is too weak for Hyprland.

- Firmware **UEFI**, 4 vCPUs, 6 GB RAM, 60 GB qcow2 disk
- Video **Virtio** with **3D acceleration**; Display **Spice**, listen type **None**, **OpenGL** on
- Take a snapshot after the base Arch install, then test `install.sh` against that clean snapshot

`hosts/vm.lua` turns off hardware cursors (otherwise the cursor disappears on virtio-gpu) and lowers blur passes.

## Hybrid GPUs

On laptops with integrated + NVIDIA graphics, the desktop runs on the integrated GPU. Use `prime-run <app>` to run something on the NVIDIA card.
If an external monitor wired to the NVIDIA GPU stays black, set `AQ_DRM_DEVICES` in `hosts/laptop.lua` (see the Hyprland wiki, "Multi-GPU").

## Roadmap

- [x] AGS app launcher (replaces rofi)
- [x] AGS notification popups (replaces mako)
- [x] Notification history + do-not-disturb
- [x] Quick settings: Wi-Fi, Bluetooth, volume, brightness, media, power menu
- [x] Theme switcher (Latte ↔ Mocha)
