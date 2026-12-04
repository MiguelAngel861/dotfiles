#!/usr/bin/env bash

SOURCE="@DEFAULT_AUDIO_SOURCE@"
LED="platform::micmute"
NOTIF_ID=9996    # ID fijo distinto a volumen (9998) y brillo (9999)

wpctl set-mute "$SOURCE" toggle

# ── Leer estado real + LED + notificación en background ───
(
    state=$(wpctl get-volume "$SOURCE")

    if [[ $state == *MUTED* ]]; then
        brightnessctl -d "$LED" set 1 -q &
        icon="󰍭"
        label="Muteado"
    else
        brightnessctl -d "$LED" set 0 -q &
        icon="󰍬"
        label="Activo"
    fi

    exec dunstify \
        --appname="micmute" \
        --replace="$NOTIF_ID" \
        --urgency=low \
        --timeout=1500 \
        "$icon  Micrófono" "$label"
) &