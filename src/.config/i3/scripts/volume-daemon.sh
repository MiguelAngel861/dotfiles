#!/usr/bin/env bash

# ============================================================
#   volume-daemon.sh — Daemon persistente de volumen (i3)
# ============================================================

SINK="@DEFAULT_AUDIO_SINK@"
STEP=2
NOTIF_ID=9998
LED="platform::mute"
RUN_DIR="${XDG_RUNTIME_DIR:-/tmp}"
FIFO="$RUN_DIR/volume-control-${UID}.fifo"
PIDFILE="$RUN_DIR/volume-daemon-${UID}.pid"
LOCK="$RUN_DIR/volume-daemon-${UID}.lock"

# Reemplaza instancia previa (ej. al recargar i3 con $mod+Shift+r)
if [[ -r "$PIDFILE" ]]; then
    old_pid=$(< "$PIDFILE")
    if [[ "$old_pid" =~ ^[0-9]+$ && "$old_pid" != "$$" ]]; then
        kill "$old_pid" 2>/dev/null || true
    fi
fi

exec 9>"$LOCK"
flock -w 2 9 || exit 0
printf '%s\n' "$$" > "$PIDFILE"

cleanup() {
    if [[ -r "$PIDFILE" && $(< "$PIDFILE") == "$$" ]]; then
        rm -f "$PIDFILE" "$FIFO"
    fi
}
trap 'cleanup; exit 0' HUP TERM INT
trap 'cleanup' EXIT

[[ -p "$FIFO" ]] || { rm -f "$FIFO"; mkfifo -m 600 "$FIFO"; }
exec 8<>"$FIFO"

while :; do
    if ! read -r -t 10 -u 8 cmd; then
        [[ -n "${I3SOCK:-}" && ! -S "$I3SOCK" ]] && break
        continue
    fi
    [[ -n "${I3SOCK:-}" && ! -S "$I3SOCK" ]] && break

    net=0
    case "$cmd" in
        up)   ((net += STEP)) ;;
        down) ((net -= STEP)) ;;
        *)    continue ;;
    esac

    # Drena pulsaciones acumuladas en el FIFO para aplicarlas en un solo paso
    while read -r -t 0.001 -u 8 next_cmd; do
        case "$next_cmd" in
            up)   ((net += STEP)) ;;
            down) ((net -= STEP)) ;;
        esac
    done

    # shortcut: depende de sync-audio-leds.sh para reflejar mutes externos en el LED
    if [[ -r "/sys/class/leds/$LED/brightness" && $(< "/sys/class/leds/$LED/brightness") == 1 ]]; then
        wpctl set-mute "$SINK" 0 9>&-
    fi

    if (( net > 0 )); then
        wpctl set-volume -l 1.0 "$SINK" "${net}%+" 9>&-
    elif (( net < 0 )); then
        wpctl set-volume -l 1.0 "$SINK" "${net#-}%-" 9>&-
    fi

    vol_info=$(wpctl get-volume "$SINK" 9>&-) || continue
    if [[ $vol_info =~ ([0-9]+)\.([0-9]{2}) ]]; then
        current=$(( 10#${BASH_REMATCH[1]} * 100 + 10#${BASH_REMATCH[2]} ))
    else
        continue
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
done
