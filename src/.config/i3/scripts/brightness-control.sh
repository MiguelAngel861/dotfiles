#!/usr/bin/env bash

STEP=5
NOTIF_ID=9999    # ID fijo para que dunst reemplace la notificación en vez de apilarlas
direction="$1"

case "$direction" in
    up)   delta="${STEP}%+" ;;
    down) delta="${STEP}%-" ;;
    *)
        echo "Uso: $0 {up|down}" >&2
        exit 1
        ;;
esac

info=$(brightnessctl -m set "$delta")
if [[ $info =~ ,([0-9]+)%, ]]; then
    value="${BASH_REMATCH[1]}"
else
    value=0
fi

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