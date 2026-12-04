#!/usr/bin/env bash

# ============================================================
#   volume-control.sh — Tokyo Night (Night)
# ============================================================

SINK="@DEFAULT_AUDIO_SINK@"
STEP=2
NOTIF_ID=9998
LED="platform::mute"
RUN_DIR="${XDG_RUNTIME_DIR:-/tmp}"
LOCK="$RUN_DIR/volume-control.lock"
STAMP="$RUN_DIR/volume-control.stamp"
direction="$1"

case "$direction" in
    up)   delta="${STEP}%+" ;;
    down) delta="${STEP}%-" ;;
    *)
        echo "Uso: $0 {up|down}" >&2
        exit 1
        ;;
esac

# ── Desmutear + LED solo si estaba muteado (0 forks si ya está activo) ─
if [[ -r "/sys/class/leds/$LED/brightness" && $(< "/sys/class/leds/$LED/brightness") == 1 ]]; then
    wpctl set-mute "$SINK" 0 &
    brightnessctl -d "$LED" set 0 -q &
fi

# ── Aplicar volumen en 1 paso con tope al 100% ────────────
wpctl set-volume -l 1.0 "$SINK" "$delta"

# ── Notificación coalescida en background (sin perder el último valor) ─
printf '%s-%s\n' "$$" "${EPOCHREALTIME:-$RANDOM}" > "$STAMP"
(
    exec 9>"$LOCK"
    flock -n 9 || exit 0

    while :; do
        seen=$(< "$STAMP")
        vol_info=$(wpctl get-volume "$SINK" 9>&-)

        # Autocorrige si se muteó desde wiremix sin encender el LED
        if [[ $vol_info == *MUTED* ]]; then
            wpctl set-mute "$SINK" 0 9>&- &
            brightnessctl -d "$LED" set 0 -q 9>&- &
        fi

        if [[ $vol_info =~ ([0-9]+)\.([0-9]{2}) ]]; then
            current=$(( 10#${BASH_REMATCH[1]} * 100 + 10#${BASH_REMATCH[2]} ))
        else
            current=0
        fi

        if   [ "$current" -eq 0 ];  then icon="󰝟"
        elif [ "$current" -lt 33 ]; then icon="󰕿"
        elif [ "$current" -lt 66 ]; then icon="󰖀"
        else                             icon="󰕾"
        fi

        dunstify \
            --appname="volume" \
            --replace="$NOTIF_ID" \
            --urgency=low \
            --timeout=1500 \
            --hints="int:value:$current" \
            "$icon  Volumen" "$current%" 9>&-

        [[ $(< "$STAMP") != "$seen" ]] && continue

        exec 9>&-
        [[ $(< "$STAMP") == "$seen" ]] && break
        exec 9>"$LOCK"
        flock -n 9 || break
    done
) &