#!/usr/bin/env bash

# Sincroniza los LEDs de mute (audio y micrófono) con el estado real de PipeWire
# sin importar qué app (teclas, Polybar, wiremix, navegador) cambie el estado.

LOCK="${XDG_RUNTIME_DIR:-/tmp}/sync-audio-leds-${UID}.lock"
exec 9>"$LOCK"
flock -n 9 || exit 0

trap 'pkill -P $$ 2>/dev/null; exit 0' TERM INT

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
    sync_all
    while read -r line; do
        case "$line" in
            *" on sink #"*)   sync_led @DEFAULT_AUDIO_SINK@   platform::mute ;;
            *" on source #"*) sync_led @DEFAULT_AUDIO_SOURCE@ platform::micmute ;;
            *" on server #"*) sync_all ;;
        esac
    done < <(LC_ALL=C exec pactl subscribe 9>&-)
    sleep 2
done
