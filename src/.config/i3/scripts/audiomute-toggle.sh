#!/usr/bin/env bash
# 
SINK="@DEFAULT_AUDIO_SINK@"
NOTIF_ID=9998

wpctl set-mute "$SINK" toggle

# ── Leer estado real + notificación en background ─────────
(
    vol_info=$(wpctl get-volume "$SINK")

    if [[ $vol_info == *MUTED* ]]; then
        exec dunstify \
            --appname="volume" \
            --replace="$NOTIF_ID" \
            --urgency=low \
            --timeout=1500 \
            "󰝟  Volumen" "Muteado"
    else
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