#!/usr/bin/env bash

# ============================================================
#   micmute-toggle.sh — Tokyo Night (Night)
# ============================================================

LED="platform::micmute"
NOTIF_ID=9996    # ID fijo distinto a volumen (9998) y brillo (9999)

# ── Leer estado actual del LED (como fuente de verdad) ───────
if [[ -r "/sys/class/leds/$LED/brightness" ]]; then
    led_state=$(< "/sys/class/leds/$LED/brightness")
else
    led_state=$(brightnessctl -d "$LED" get)
fi

if [ "$led_state" = "1" ]; then
    mute=0
    icon="󰍬"
    label="Activo"
else
    mute=1
    icon="󰍭"
    label="Muteado"
fi

brightnessctl -d "$LED" set "$mute" -q &
wpctl set-mute @DEFAULT_AUDIO_SOURCE@ "$mute"
dunstify \
    --appname="micmute" \
    --replace="$NOTIF_ID" \
    --urgency=low \
    --timeout=1500 \
    "$icon  Micrófono" "$label" &