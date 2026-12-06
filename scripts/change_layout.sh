#!/usr/bin/env bash

set -uo pipefail

desktop=${XDG_CURRENT_DESKTOP:-}
if [[ "${desktop,,}" == *umbriel* ]]; then
    FILE="$HOME/.config/umbriel/input.toml"
    COMPOSITOR=umbriel
else
    FILE="$HOME/.config/niri/cfg/input.kdl"
    COMPOSITOR=niri
fi

A='grp:win_space_toggle'
B='ctrl:swapcaps,grp:lctrl_toggle'

if [[ "$COMPOSITOR" == umbriel ]]; then
    current=$(sed -n 's/^[[:space:]]*options[[:space:]]*=[[:space:]]*"\([^"]*\)".*/\1/p' "$FILE" | head -n 1)
else
    current=$(grep -oP 'options "\K[^"]+' "$FILE")
fi

# --on / --off принудительно задают раскладку,
# без аргументов скрипт переключает её (старое поведение).
ACTION=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --on)
            ACTION="on"
            ;;
        --off)
            ACTION="off"
            ;;
        -h|--help)
            echo "usage: ${0##*/} [--on | --off]" >&2
            exit 0
            ;;
        *)
            echo "${0##*/}: unknown argument: $1" >&2
            echo "usage: ${0##*/} [--on | --off]" >&2
            exit 2
            ;;
    esac
    shift
done

set_layout() {
    local new="$1"
    local label="$2"
    if [[ "$COMPOSITOR" == umbriel ]]; then
        sed -i "s/^[[:space:]]*options = \".*\"/options = \"$new\"/" "$FILE"
        umbriel msg config-reload || return 1
        if [[ "$new" == "$B" ]]; then
            # Umbriel сохраняет Caps Lock при смене XKB-карты; зажатый Ctrl
            # из хоткея может включить его заново при возврате swapcaps.
            # Явное включение и выключение снимает блокировку независимо
            # от прежнего состояния (простое -m не сбрасывает чужой lock).
            wtype -M capslock -m capslock || return 1
        fi
    else
        sed -i "s/options \".*\"/options \"$new\"/" "$FILE"
    fi
    notify-send -u low -t 1500 "Layout" "$label"
}

case "$ACTION" in
    on)
        set_layout "$A" "Layout switched to DEFAULT"
        ;;
    off)
        set_layout "$B" "Layout switched to SWAPCAPS"
        ;;
    *)
        if [[ "$current" == "$A" ]]; then
            set_layout "$B" "Layout switched to SWAPCAPS"
        else
            set_layout "$A" "Layout switched to DEFAULT"
        fi
        ;;
esac
