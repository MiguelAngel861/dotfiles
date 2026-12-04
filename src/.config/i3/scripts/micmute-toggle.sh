#!/usr/bin/env bash

SOURCE="@DEFAULT_AUDIO_SOURCE@"
NOTIF_ID=9996    # ID fijo distinto a volumen (9998) y brillo (9999)

wpctl set-mute "$SOURCE" toggle

# ── Leer estado real + notificación en background ─────────
(
    state=$(wpctl get-volume "$SOURCE")

    if [[ $state == *MUTED* ]]; then
        icon="󰍭"
        label="Muteado"
    else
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