#!/usr/bin/env bash

STEP=5
MIN=0
MAX=100
direction="$1"

# ID fijo para que dunst reemplace la notificación en vez de apilarlas
NOTIF_ID=9999

get_brightness() {
    local info
    info=$(brightnessctl -m 2>/dev/null)
    if [[ $info =~ ,([0-9]+)%$ ]]; then
        echo "${BASH_REMATCH[1]}"
    else
        local current=$(brightnessctl get)
        local max=$(brightnessctl max)
        echo $(( current * 100 / max ))
    fi
}

set_brightness() {
    brightnessctl set "$1%" -q   # -q silencia la salida de brightnessctl
}

notify_brightness() {
    local value="$1"

    # Icono según nivel
    if   [ "$value" -ge 75 ]; then icon="󰃠"
    elif [ "$value" -ge 50 ]; then icon="󰃟"
    elif [ "$value" -ge 25 ]; then icon="󰃞"
    else                           icon="󰃝"
    fi

    dunstify \
        --appname="brightness" \
        --replace="$NOTIF_ID" \
        --urgency=low \
        --timeout=1500 \
        --hints="int:value:$value" \
        "$icon  Brillo" "$value%" &
}

case "$direction" in
    up)
        current=$(get_brightness)
        target=$((current + STEP))
        [ "$target" -gt "$MAX" ] && target="$MAX"
        set_brightness "$target"
        notify_brightness "$target"
        ;;
    down)
        current=$(get_brightness)
        target=$((current - STEP))
        [ "$target" -lt "$MIN" ] && target="$MIN"
        set_brightness "$target"
        notify_brightness "$target"
        ;;
    *)
        echo "Uso: $0 {up|down}"
        exit 1
        ;;
esac