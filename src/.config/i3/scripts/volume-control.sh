#!/usr/bin/env bash

# ============================================================
#   volume-control.sh — Tokyo Night (Night)
# ============================================================

SINK="@DEFAULT_SINK@"
STEP=2
MAX=100
NOTIF_ID=9998
LED="platform::mute"
RUN_DIR="${XDG_RUNTIME_DIR:-/tmp}"
LOCK="$RUN_DIR/volume-control-${UID}.lock"
STAMP="$RUN_DIR/volume-control-${UID}.stamp"
direction="$1"

case "$direction" in
    up)   delta="+${STEP}%" ;;
    down) delta="-${STEP}%" ;;
    *)
        echo "Uso: $0 {up|down}" >&2
        exit 1
        ;;
esac

# ── Desmutear solo si el LED indica mute (0 forks si ya está activo) ─
# shortcut: depende de sync-audio-leds.sh para reflejar mutes externos en el LED
if [[ -r "/sys/class/leds/$LED/brightness" && $(< "/sys/class/leds/$LED/brightness") == 1 ]]; then
    pactl set-sink-mute "$SINK" 0 &
fi

# ── Aplicar volumen en 1 paso ─────────────────────────────
pactl set-sink-volume "$SINK" "$delta"

# ── Notificación coalescida + tope 100% en background ─────
printf '%s-%s\n' "$$" "${EPOCHREALTIME:-$RANDOM}" > "$STAMP"
(
    exec 9>"$LOCK"
    flock -n 9 || exit 0

    while :; do
        seen=$(< "$STAMP")
        vol_info=$(pactl get-sink-volume "$SINK" 9>&-)

        if [[ $vol_info =~ ([0-9]+)% ]]; then
            current="${BASH_REMATCH[1]}"
        else
            current=0
        fi

        if [ "$current" -gt "$MAX" ]; then
            pactl set-sink-volume "$SINK" "${MAX}%" 9>&-
            current="$MAX"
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