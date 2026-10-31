#!/usr/bin/env bash

# ============================================================
#   audiomute-toggle.sh — Everforest Hard
# ============================================================

SINK="@DEFAULT_SINK@"
LED="platform::mute"
NOTIF_ID=9998

# ── Leer estado ANTES de actuar (elimina el sleep) ───────
current=$(pactl get-sink-mute "$SINK")

if [ "$1" = "toggle" ]; then
    pactl set-sink-mute "$SINK" toggle
elif [ "$1" = "off" ]; then
    pactl set-sink-mute "$SINK" 0
fi

# ── LED + notificación según nuevo estado ─────────────────
if [ "$1" = "off" ] || echo "$current" | grep -q "yes"; then
    # off forzado, o estaba muteado → ahora activo
    brightnessctl -d "$LED" set 0 -q

    current_vol=$(pactl get-sink-volume "$SINK" | grep -o '[0-9]\+%' | head -n1 | tr -d '%')

    dunstify \
        --appname="volume" \
        --replace="$NOTIF_ID" \
        --urgency=low \
        --timeout=1500 \
        --hints="int:value:$current_vol" \
        "󰕾  Volumen" "$current_vol%"
else
    # Estaba activo → ahora muteado
    brightnessctl -d "$LED" set 1 -q

    dunstify \
        --appname="volume" \
        --replace="$NOTIF_ID" \
        --urgency=low \
        --timeout=1500 \
        "󰝟  Volumen" "Muteado"
fi