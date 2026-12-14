#!/usr/bin/env bash

# Sincroniza los LEDs de mute (audio y micrófono) con el estado real de PipeWire
# sin importar qué app (teclas, Polybar, wiremix, navegador) cambie el estado.

RUN_DIR="${XDG_RUNTIME_DIR:-/tmp}"
PIDFILE="$RUN_DIR/sync-audio-leds-${UID}.pid"
LOCK="$RUN_DIR/sync-audio-leds-${UID}.lock"
SUB_PID=""

# Reemplaza instancia previa (evita que una sesión vieja de logind bloquee la nueva)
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
    [[ -n "$SUB_PID" ]] && kill "$SUB_PID" 2>/dev/null || true
    [[ -r "$PIDFILE" && $(< "$PIDFILE") == "$$" ]] && rm -f "$PIDFILE"
}
trap 'cleanup; exit 0' HUP TERM INT
trap 'cleanup' EXIT

sync_led() {
    local target="$1" led="$2" sysfs="/sys/class/leds/$2/brightness"
    local state want cur=""

    state=$(wpctl get-volume "$target" 9>&- 2>/dev/null) || return 0
    [[ $state == *MUTED* ]] && want=1 || want=0

    [[ -r "$sysfs" ]] && cur=$(< "$sysfs")
    [[ "$cur" == "$want" ]] && return 0

    brightnessctl -d "$led" set "$want" -q 9>&-
}

sync_all() {
    sync_led @DEFAULT_AUDIO_SINK@   platform::mute
    sync_led @DEFAULT_AUDIO_SOURCE@ platform::micmute
}

while :; do
    # Salir si la sesión i3 que lanzó este script ya terminó
    [[ -n "${I3SOCK:-}" && ! -S "$I3SOCK" ]] && break
    sync_all
    exec 8< <(LC_ALL=C exec pactl subscribe 9>&-)
    SUB_PID=$!
    while :; do
        if ! read -r -t 10 -u 8 line; then
            rc=$?
            [[ -n "${I3SOCK:-}" && ! -S "$I3SOCK" ]] && exit 0
            (( rc > 128 )) && continue
            break
        fi
        [[ -n "${I3SOCK:-}" && ! -S "$I3SOCK" ]] && exit 0
        case "$line" in
            *" on sink #"*)   sync_led @DEFAULT_AUDIO_SINK@   platform::mute ;;
            *" on source #"*) sync_led @DEFAULT_AUDIO_SOURCE@ platform::micmute ;;
            *" on server #"*) sync_all ;;
        esac
    done
    exec 8<&-
    kill "$SUB_PID" 2>/dev/null || true
    SUB_PID=""
    sleep 2
done
