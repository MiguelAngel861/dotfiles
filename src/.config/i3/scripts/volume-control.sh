#!/usr/bin/env bash

# ============================================================
#   volume-control.sh — Everforest Hard
# ============================================================

SINK="@DEFAULT_SINK@"
STEP=2
MAX=100
NOTIF_ID=9998
LED="platform::mute"
direction="$1"

# ── Desmutear + LED directo ───────────────────────────────
pactl set-sink-mute "$SINK" 0 &
brightnessctl -d "$LED" set 0 -q &

# ── Volumen actual ────────────────────────────────────────
vol_info=$(pactl get-sink-volume "$SINK")
if [[ $vol_info =~ ([0-9]+)% ]]; then
    current="${BASH_REMATCH[1]}"
else
    current=0
fi

# ── Calcular target ───────────────────────────────────────
case "$direction" in
    up)
        target=$((current + STEP))
        [ "$target" -gt "$MAX" ] && target="$MAX"
        ;;
    down)
        target=$((current - STEP))
        [ "$target" -lt 0 ] && target=0
        ;;
    *)
        echo "Uso: $0 {up|down}"
        exit 1
        ;;
esac

# ── Aplicar volumen ───────────────────────────────────────
pactl set-sink-volume "$SINK" "${target}%"

# ── Icono según nivel ─────────────────────────────────────
if   [ "$target" -eq 0 ];  then icon="󰝟"
elif [ "$target" -lt 33 ]; then icon="󰕿"
elif [ "$target" -lt 66 ]; then icon="󰖀"
else                             icon="󰕾"
fi

# ── Notificación ──────────────────────────────────────────
dunstify \
    --appname="volume" \
    --replace="$NOTIF_ID" \
    --urgency=low \
    --timeout=1500 \
    --hints="int:value:$target" \
    "$icon  Volumen" "$target%" &