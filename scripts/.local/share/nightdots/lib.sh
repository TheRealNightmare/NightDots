# Shared helpers for nightdots-* scripts. Source, don't run.
# shellcheck shell=bash

ND_CONFIG="$HOME/.config/nightdots"          # user choices (theme, wallpaper, perf, nightlight)
ND_CACHE="$HOME/.cache/nightdots"            # generated files (stills, thumbs, weather)
ND_SHARED="/usr/local/share/nightdots"       # world-readable copy for the login screen
mkdir -p "$ND_CONFIG" "$ND_CACHE"

nd_get() {  # nd_get <name> <default>
    local v
    v="$(head -n1 "$ND_CONFIG/$1" 2>/dev/null || true)"
    echo "${v:-$2}"
}

nd_set() {  # nd_set <name> <value>
    printf '%s\n' "$2" > "$ND_CONFIG/$1"
}

nd_in_hyprland() { [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; }

nd_notify() {  # nd_notify <title> <body> [icon]
    command -v notify-send >/dev/null || return 0
    notify-send -a NightDots -i "${3:-dialog-information-symbolic}" "$1" "${2:-}" || true
}

nd_on_battery() {  # true when a battery exists and no AC adapter is online
    local ps online=0 has_bat=0
    for ps in "${ND_SYSFS:-/sys}"/class/power_supply/*; do
        [[ -r "$ps/type" ]] || continue
        case "$(cat "$ps/type")" in
            Mains|USB) [[ "$(cat "$ps/online" 2>/dev/null)" == 1 ]] && online=1 ;;
            Battery)   has_bat=1 ;;
        esac
    done
    (( has_bat && !online ))
}
