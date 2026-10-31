#!/usr/bin/env bash

# ============================================================
#   micmute-toggle.sh — Everforest Hard
# ============================================================

SOURCE="@DEFAULT_SOURCE@"
LED="platform::micmute"
NOTIF_ID=9996    # ID fijo distinto a volumen (9998) y brillo (9999)

# ── Leer estado actual del LED (como fuente de verdad) ───────
led_state=$(brightnessctl -d "$LED" get)

if [ "$led_state" = "1" ]; then
    # LED está encendido (estaba muteado) → queremos desmutear
    # Desmuteamos el predeterminado y también todos los micrófonos disponibles
    wpctl set-mute @DEFAULT_AUDIO_SOURCE@ 0
    for id in $(wpctl status | grep -iE 'source|capture' | grep -oP '\b\d+\b(?=\.)'); do
        wpctl set-mute "$id" 0 2>/dev/null || true
    done
    
    brightnessctl -d "$LED" set 0 -q

    dunstify \
        --appname="micmute" \
        --replace="$NOTIF_ID" \
        --urgency=low \
        --timeout=1500 \
        "󰍬  Micrófono" "Activo"
else
    # LED está apagado (estaba activo) → queremos mutear
    wpctl set-mute @DEFAULT_AUDIO_SOURCE@ 1
    for id in $(wpctl status | grep -iE 'source|capture' | grep -oP '\b\d+\b(?=\.)'); do
        wpctl set-mute "$id" 1 2>/dev/null || true
    done

    brightnessctl -d "$LED" set 1 -q

    dunstify \
        --appname="micmute" \
        --replace="$NOTIF_ID" \
        --urgency=low \
        --timeout=1500 \
        "󰍭  Micrófono" "Muteado"
fi