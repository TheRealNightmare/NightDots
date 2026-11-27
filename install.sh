#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────
#  NightDots installer — Arch Linux + Hyprland
#
#  ./install.sh                     auto-detect machine type and GPU
#  ./install.sh --host desktop      force host: desktop | laptop | vm
#  ./install.sh --gpu nvidia        force GPU:  nvidia | hybrid | amd | intel | none
#  ./install.sh --no-packages       only link dotfiles, skip pacman/paru/drivers
#  ./install.sh --full              also install heavy extras on low-RAM machines (VS Code)
# ─────────────────────────────────────────────────────────────
set -euo pipefail

DOTS="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STOW_PKGS=(hypr kitty zsh starship ags nvim tmux wallpapers scripts apps fonts)
BACKUP_DIR="$HOME/.nightdots-backup/$(date +%Y%m%d-%H%M%S)"
HYPR_DIR="$DOTS/hypr/.config/hypr"
HOST=""
GPU=""
INSTALL_PACKAGES=1
FULL=0

c_info=$'\e[1;35m'; c_ok=$'\e[1;32m'; c_warn=$'\e[1;33m'; c_err=$'\e[1;31m'; c_off=$'\e[0m'
info() { printf '%s::%s %s\n' "$c_info" "$c_off" "$*"; }
ok()   { printf '%s ✓%s %s\n' "$c_ok" "$c_off" "$*"; }
warn() { printf '%s !%s %s\n' "$c_warn" "$c_off" "$*"; }
die()  { printf '%s ✗%s %s\n' "$c_err" "$c_off" "$*" >&2; exit 1; }

while [[ $# -gt 0 ]]; do
    case "$1" in
        --host)        HOST="${2:-}"; shift 2 ;;
        --gpu)         GPU="${2:-}"; shift 2 ;;
        --no-packages) INSTALL_PACKAGES=0; shift ;;
        --full)        FULL=1; shift ;;
        -h|--help)     sed -n '2,11p' "$0"; exit 0 ;;
        *)             die "Unknown option: $1" ;;
    esac
done

# ── Checks ──────────────────────────────────────────────────
[[ $EUID -eq 0 ]] && die "Run as your normal user, not root (sudo is used when needed)."
[[ -f /etc/arch-release ]] || die "This installer is for Arch Linux."
command -v lspci >/dev/null || sudo pacman -S --needed --noconfirm pciutils

# ── Hardware profile (GPU class, RAM, video-decode driver) ──
eval "$("$DOTS/scripts/.local/bin/nightdots-hwinfo" --refresh)"
LOW_RAM=0
(( ND_RAM_GB > 0 && ND_RAM_GB <= 4 )) && LOW_RAM=1

# ── Detect machine type ─────────────────────────────────────
if [[ -z "$HOST" ]]; then
    if [[ "$(systemd-detect-virt 2>/dev/null || true)" != "none" ]]; then
        HOST=vm
    elif compgen -G "/sys/class/power_supply/BAT*" >/dev/null; then
        HOST=laptop
    else
        HOST=desktop
    fi
fi
[[ -f "$HYPR_DIR/hosts/$HOST.lua" ]] || die "No host profile: hosts/$HOST.lua"

# ── Detect GPU ──────────────────────────────────────────────
if [[ -z "$GPU" ]]; then
    gpus="$(lspci -nn | grep -Ei 'vga|3d|display' || true)"
    has_nvidia=0; has_amd=0; has_intel=0
    grep -qi 'nvidia' <<<"$gpus" && has_nvidia=1
    grep -Eqi 'amd|ati|radeon' <<<"$gpus" && has_amd=1
    grep -qi 'intel' <<<"$gpus" && has_intel=1

    if [[ "$HOST" == vm ]]; then
        GPU=none
    elif (( has_nvidia && (has_intel || has_amd) )); then
        GPU=hybrid
    elif (( has_nvidia )); then
        GPU=nvidia
    elif (( has_amd )); then
        GPU=amd
    elif (( has_intel )); then
        GPU=intel
    else
        GPU=none
    fi
fi
case "$GPU" in nvidia|hybrid|amd|intel|none) ;; *) die "Unknown --gpu value: $GPU" ;; esac

# Which gpu/*.lua profile Hyprland should load
case "$GPU" in
    nvidia) GPU_PROFILE=nvidia ;;
    hybrid) GPU_PROFILE=hybrid ;;
    *)      GPU_PROFILE=generic ;;
esac

info "Machine: $HOST   GPU: $GPU"

read_list() { grep -vE '^\s*(#|$)' "$1" | awk '{print $1}'; }

# Install only packages that exist in the repos. Arch renames/merges packages
# over time; one missing name must not abort the whole install.
declare -A REPO=()
pac_install() {
    local avail=() missing=() p
    for p in "$@"; do
        if [[ -n "${REPO[$p]:-}" ]]; then avail+=("$p"); else missing+=("$p"); fi
    done
    (( ${#missing[@]} )) && warn "Not in the repos, skipped: ${missing[*]}"
    (( ${#avail[@]} )) && sudo pacman -S --needed --noconfirm "${avail[@]}"
    return 0
}

# ── Packages ────────────────────────────────────────────────
if (( INSTALL_PACKAGES )); then
    info "Updating the system…"
    sudo pacman -Syu --noconfirm
    while read -r p; do REPO[$p]=1; done < <(pacman -Slq)

    info "Installing official packages…"
    mapfile -t pkgs < <(read_list "$DOTS/packages/pacman.txt")
    pac_install "${pkgs[@]}"

    # ── System tweaks (safe on every machine) ───────────────
    info "Applying system tweaks…"
    sudo sed -i -E 's/^#?ParallelDownloads.*/ParallelDownloads = 10/; s/^#Color$/Color/' /etc/pacman.conf
    sudo systemctl enable --now fstrim.timer paccache.timer 2>/dev/null || true       # SSD trim, prune old packages
    sudo systemctl enable --now power-profiles-daemon.service 2>/dev/null || true     # used by nightdots-perf

    # ── GPU drivers ─────────────────────────────────────────
    gpu_pkgs=()
    case "$GPU" in
        nvidia) mapfile -t gpu_pkgs < <(read_list "$DOTS/packages/gpu-nvidia.txt") ;;
        hybrid)
            mapfile -t gpu_pkgs < <(read_list "$DOTS/packages/gpu-nvidia.txt"; read_list "$DOTS/packages/gpu-hybrid.txt")
            # plus the driver for the integrated GPU
            if lspci | grep -Eqi 'vga.*(amd|ati|radeon)'; then
                mapfile -t -O "${#gpu_pkgs[@]}" gpu_pkgs < <(read_list "$DOTS/packages/gpu-amd.txt")
            else
                mapfile -t -O "${#gpu_pkgs[@]}" gpu_pkgs < <(read_list "$DOTS/packages/gpu-intel.txt")
            fi ;;
        amd)    mapfile -t gpu_pkgs < <(read_list "$DOTS/packages/gpu-amd.txt") ;;
        intel)  mapfile -t gpu_pkgs < <(read_list "$DOTS/packages/gpu-intel.txt") ;;
    esac

    # Hardware video decoding (live wallpapers, browsers): newer vs older Intel
    case "$ND_INTEL_VA" in
        iHD)  gpu_pkgs+=(intel-media-driver) ;;
        i965) gpu_pkgs+=(libva-intel-driver) ;;
    esac

    if [[ "$GPU" == nvidia || "$GPU" == hybrid ]]; then
        # DKMS needs headers for every installed kernel (linux, linux-lts, linux-zen…)
        for k in $(pacman -Qq | grep -E '^linux(-lts|-zen|-hardened)?$'); do
            gpu_pkgs+=("$k-headers")
        done
    fi

    if (( ${#gpu_pkgs[@]} )); then
        info "Installing GPU drivers: ${gpu_pkgs[*]}"
        pac_install "${gpu_pkgs[@]}"
    fi

    if [[ "$GPU" == nvidia || "$GPU" == hybrid ]]; then
        info "Configuring NVIDIA kernel modesetting…"
        printf 'options nvidia_drm modeset=1 fbdev=1\noptions nvidia NVreg_PreserveVideoMemoryAllocations=1\n' \
            | sudo tee /etc/modprobe.d/nightdots-nvidia.conf >/dev/null
        # Load the NVIDIA modules early (before the display starts)
        if ! grep -Eq '^MODULES=\(.*nvidia_drm' /etc/mkinitcpio.conf; then
            sudo sed -i -E 's/^MODULES=\((.*)\)/MODULES=(\1 nvidia nvidia_modeset nvidia_uvm nvidia_drm)/; s/\( +/(/' /etc/mkinitcpio.conf
        fi
        sudo mkinitcpio -P
        sudo systemctl enable nvidia-suspend.service nvidia-hibernate.service nvidia-resume.service 2>/dev/null || true
        ok "NVIDIA set up (takes effect after reboot)"
    fi

    # ── AUR ─────────────────────────────────────────────────
    if ! command -v paru >/dev/null; then
        info "Installing paru (AUR helper)…"
        tmp="$(mktemp -d)"
        git clone --depth 1 https://aur.archlinux.org/paru-bin.git "$tmp/paru-bin"
        (cd "$tmp/paru-bin" && makepkg -si --noconfirm)
        rm -rf "$tmp"
    fi

    # ── Low-RAM tuning (≤ 4 GB) ──────────────────────────────
    if (( LOW_RAM )); then
        info "Low RAM (${ND_RAM_GB} GB): enabling compressed RAM swap (zram)…"
        pac_install zram-generator
        if [[ ! -f /etc/systemd/zram-generator.conf ]]; then
            printf '[zram0]\nzram-size = ram\ncompression-algorithm = zstd\n' | sudo tee /etc/systemd/zram-generator.conf >/dev/null
        fi
        # Recommended kernel settings for zram (Arch wiki)
        printf 'vm.swappiness = 180\nvm.watermark_boost_factor = 0\nvm.watermark_scale_factor = 125\nvm.page-cluster = 0\n' \
            | sudo tee /etc/sysctl.d/99-nightdots-zram.conf >/dev/null
        sudo systemctl daemon-reload
        sudo systemctl start systemd-zram-setup@zram0.service 2>/dev/null || true
        sudo sysctl --system >/dev/null 2>&1 || true
        ok "zram enabled"
    fi

    info "Installing AUR packages…"
    mapfile -t aur < <(read_list "$DOTS/packages/aur.txt")
    if (( LOW_RAM && ! FULL )); then
        mapfile -t aur < <(printf '%s\n' "${aur[@]}" | grep -vx 'visual-studio-code-bin')
        warn "Low RAM: skipping VS Code (install later with: paru -S visual-studio-code-bin, or rerun with --full)"
    fi
    paru -S --needed --noconfirm "${aur[@]}" \
        || warn "Some AUR packages failed — rerun later: paru -S --needed \$(grep -vE '^(#|$)' packages/aur.txt)"

    # AGS handles notifications now; mako would grab the notification D-Bus name first
    if pacman -Qq mako >/dev/null 2>&1; then
        info "Removing mako (replaced by AGS notifications)…"
        sudo pacman -Rns --noconfirm mako || true
        rm -f "$HOME/.config/mako/config"
    fi

    if [[ "$HOST" == vm ]]; then
        info "Installing VM guest tools…"
        mapfile -t vmp < <(read_list "$DOTS/packages/vm.txt")
        pac_install "${vmp[@]}"
        sudo systemctl enable --now qemu-guest-agent.service 2>/dev/null || true
    fi
    ok "Packages done"
fi

command -v stow >/dev/null || die "GNU stow is missing (sudo pacman -S stow)."

# ── Back up files that would block stow ─────────────────────
info "Checking for existing configs…"
for pkg in "${STOW_PKGS[@]}"; do
    while IFS= read -r -d '' src; do
        rel="${src#"$DOTS/$pkg/"}"
        target="$HOME/$rel"
        if [[ -e "$target" && ! -L "$target" ]]; then
            mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
            mv "$target" "$BACKUP_DIR/$rel"
            warn "Backed up ~/$rel"
        fi
    done < <(find "$DOTS/$pkg" -type f -print0)
done
# An auto-generated hyprland.conf from a first launch is not used, move it aside
if [[ -f "$HOME/.config/hypr/hyprland.conf" && ! -L "$HOME/.config/hypr/hyprland.conf" ]]; then
    mkdir -p "$BACKUP_DIR/.config/hypr"
    mv "$HOME/.config/hypr/hyprland.conf" "$BACKUP_DIR/.config/hypr/"
    warn "Backed up old ~/.config/hypr/hyprland.conf"
fi

# ── Link dotfiles ───────────────────────────────────────────
# Remove links left behind by files that were moved/deleted in the repo
find "$HOME/.config" "$HOME/.local" -xtype l -lname "$DOTS/*" -print -delete 2>/dev/null \
    | sed "s|^$HOME|~|; s|^| removed stale link |" || true

info "Linking dotfiles with stow…"
stow --dir="$DOTS" --target="$HOME" --no-folding --restow "${STOW_PKGS[@]}"
ln -sfn "hosts/$HOST.lua"       "$HOME/.config/hypr/host.lua"
ln -sfn "gpu/$GPU_PROFILE.lua"  "$HOME/.config/hypr/gpu.lua"
ok "Dotfiles linked (host.lua -> $HOST, gpu.lua -> $GPU_PROFILE)"


# ── Shell ───────────────────────────────────────────────────
if [[ "$(getent passwd "$USER" | cut -d: -f7)" != "$(command -v zsh)" ]]; then
    info "Setting zsh as your login shell…"
    chsh -s "$(command -v zsh)" || warn "chsh failed — run: chsh -s \$(which zsh)"
fi

# ── Services ────────────────────────────────────────────────
if (( INSTALL_PACKAGES )); then
    info "Enabling services…"
    sudo systemctl enable NetworkManager.service bluetooth.service 2>/dev/null || true
    systemctl --user enable pipewire.socket pipewire-pulse.socket wireplumber.service 2>/dev/null || true
fi

# ── Shared folder the login screen can read ─────────────────
# (wallpaper still, avatar, light/dark mode — kept in sync by nightdots-* scripts)
sudo install -d -o "$USER" -g "$(id -gn)" -m 755 /usr/local/share/nightdots

# ── SDDM login screen (custom NightDots theme) ──────────────
if pacman -Qq sddm >/dev/null 2>&1; then
    info "Installing the NightDots login theme…"
    sudo rm -rf /usr/share/sddm/themes/nightdots
    sudo cp -r "$DOTS/system/sddm/nightdots" /usr/share/sddm/themes/nightdots
    # theme.conf.user (read by SDDM) -> a file you own, so theme switches need no sudo
    [[ -f /usr/local/share/nightdots/sddm-theme.conf ]] || printf '[General]\nMode=light\n' > /usr/local/share/nightdots/sddm-theme.conf
    sudo ln -sfn /usr/local/share/nightdots/sddm-theme.conf /usr/share/sddm/themes/nightdots/theme.conf.user
    sudo install -Dm644 "$DOTS/system/sddm/nightdots.conf" /etc/sddm.conf.d/nightdots.conf
    ok "Login theme installed (preview: sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/nightdots)"
    # Only enable SDDM if no other display manager is set up
    if ! systemctl is-enabled display-manager.service >/dev/null 2>&1; then
        sudo systemctl enable sddm.service
        ok "SDDM enabled"
    fi
fi

# Login screen without a GPU: use Qt's CPU renderer (rerun the installer after enabling 3D in a VM)
if [[ -d /etc/sddm.conf.d ]]; then
    if [[ "$ND_GPU_CLASS" == software ]]; then
        printf '[General]\nGreeterEnvironment=QT_QUICK_BACKEND=software\n' | sudo tee /etc/sddm.conf.d/nightdots-software.conf >/dev/null
        ok "Login screen set to software rendering (no GPU detected)"
    else
        sudo rm -f /etc/sddm.conf.d/nightdots-software.conf
    fi
fi

# ── Folders, avatar, wallpaper, theme ───────────────────────
command -v xdg-user-dirs-update >/dev/null && xdg-user-dirs-update
mkdir -p "$HOME/Pictures/Wallpapers" "$HOME/Pictures/Screenshots" "$HOME/Videos/Recordings"
# Theme (keeps your current choice; latte on first install) — also renders the login wallpaper
theme="$(cat "$HOME/.config/nightdots/theme" 2>/dev/null || echo latte)"
"$HOME/.local/bin/nightdots-theme" "$theme" --no-reload >/dev/null
ok "Theme: $theme  (switch any time with Super+Shift+T or: nightdots-theme toggle)"
"$HOME/.local/bin/nightdots-avatar" sync || warn "Avatar sync failed (is imagemagick installed?)"
[[ -f "$HOME/.cache/nightdots/avatar-round.png" ]] && sudo install -Dm644 "$HOME/.cache/nightdots/avatar-round.png" "/usr/share/sddm/faces/$USER.face.icon"

# Fonts: Inter for apps, JetBrains Mono Nerd for code (fontconfig handles the rest)
command -v fc-cache >/dev/null && fc-cache -f >/dev/null 2>&1
if command -v gsettings >/dev/null; then
    gsettings set org.gnome.desktop.interface font-name 'Inter, Inter Variable 11' 2>/dev/null || true
    gsettings set org.gnome.desktop.interface document-font-name 'Inter, Inter Variable 11' 2>/dev/null || true
    gsettings set org.gnome.desktop.interface monospace-font-name 'JetBrainsMono Nerd Font 11' 2>/dev/null || true
    gsettings set org.gnome.desktop.interface font-antialiasing 'grayscale' 2>/dev/null || true
    gsettings set org.gnome.desktop.interface font-hinting 'slight' 2>/dev/null || true
fi

echo
info "Hardware summary"
"$DOTS/scripts/.local/bin/nightdots-hwinfo" --summary
printf '  Profile   machine: %s, GPU drivers: %s, Hyprland GPU profile: %s\n' "$HOST" "$GPU" "$GPU_PROFILE"
(( LOW_RAM )) && printf '  Low RAM   zram swap enabled%s\n' "$( (( FULL )) || echo ', VS Code skipped (use --full to include)')"
echo
ok "NightDots installed. Reboot, pick Hyprland on the login screen, and press Super+Return for a terminal."
[[ -d "$BACKUP_DIR" ]] && info "Your old configs are in $BACKUP_DIR"
exit 0
