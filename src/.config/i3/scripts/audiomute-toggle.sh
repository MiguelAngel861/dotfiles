#!/usr/bin/env bash

# ============================================================
#   audiomute-toggle.sh — Tokyo Night (Night)
# ============================================================

SINK="@DEFAULT_AUDIO_SINK@"
LED="platform::mute"
NOTIF_ID=9998

if [ "$1" = "toggle" ]; then
    wpctl set-mute "$SINK" toggle
elif [ "$1" = "off" ]; then
    wpctl set-mute "$SINK" 0
fi

# ── Leer estado real + LED + notificación en background ───
(
    vol_info=$(wpctl get-volume "$SINK")

    if [[ $vol_info == *MUTED* ]]; then
        brightnessctl -d "$LED" set 1 -q &

        exec dunstify \
            --appname="volume" \
            --replace="$NOTIF_ID" \
            --urgency=low \
            --timeout=1500 \
            "󰝟  Volumen" "Muteado"
    else
        brightnessctl -d "$LED" set 0 -q &

        if [[ $vol_info =~ ([0-9]+)\.([0-9]{2}) ]]; then
            current_vol=$(( 10#${BASH_REMATCH[1]} * 100 + 10#${BASH_REMATCH[2]} ))
        else
            current_vol=0
        fi

        exec dunstify \
            --appname="volume" \
            --replace="$NOTIF_ID" \
            --urgency=low \
            --timeout=1500 \
            --hints="int:value:$current_vol" \
            "󰕾  Volumen" "$current_vol%"
    fi
) &