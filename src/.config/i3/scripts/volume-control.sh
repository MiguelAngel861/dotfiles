#!/bin/sh

# ============================================================
#   volume-control.sh — Cliente rápido para volume-daemon.sh
# ============================================================

SINK="@DEFAULT_AUDIO_SINK@"
STEP=2
LED="platform::mute"
RUN_DIR="${XDG_RUNTIME_DIR:-/tmp}"
USER_ID="${UID:-$(id -u)}"
FIFO="$RUN_DIR/volume-control-${USER_ID}.fifo"
PIDFILE="$RUN_DIR/volume-daemon-${USER_ID}.pid"
direction="$1"

case "$direction" in
    up)   delta="${STEP}%+" ;;
    down) delta="${STEP}%-" ;;
    *)
        echo "Uso: $0 {up|down}" >&2
        exit 1
        ;;
esac

if [ -p "$FIFO" ] && [ -r "$PIDFILE" ] && read -r dpid < "$PIDFILE" 2>/dev/null && kill -0 "$dpid" 2>/dev/null; then
    if printf '%s\n' "$direction" 1<>"$FIFO" 2>/dev/null; then
        exit 0
    fi
fi

# Fallback directo si el daemon no está corriendo
if [ -r "/sys/class/leds/$LED/brightness" ] && read -r led_val < "/sys/class/leds/$LED/brightness" 2>/dev/null && [ "$led_val" = "1" ]; then
    wpctl set-mute "$SINK" 0
fi
wpctl set-volume -l 1.0 "$SINK" "$delta"
