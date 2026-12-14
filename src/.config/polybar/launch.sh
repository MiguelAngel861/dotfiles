#!/usr/bin/env bash
# =============================================
# Polybar Launch Script - Multi-monitor (i3)
# =============================================

# Terminar instancias anteriores
pkill -u "$UID" -x polybar 2>/dev/null || true
for _ in $(seq 1 25); do
    pgrep -u "$UID" -x polybar >/dev/null || break
    sleep 0.2
done
pgrep -u "$UID" -x polybar >/dev/null && pkill -9 -u "$UID" -x polybar 2>/dev/null || true

PRIMARY="eDP-1"          # Monitor de tu ThinkPad E560 (casi siempre este)
SECONDARY="DP-2"         # Cambia si tu HDMI se llama HDMI-1 o HDMI-2

# Obtener monitores conectados (1 solo xrandr, sin grep/cut extra)
CONNECTED=()
while read -r name status _; do
    [[ "$status" == "connected" ]] && CONNECTED+=("$name")
done < <(xrandr --query)

echo "Monitores detectados: ${CONNECTED[*]}"
(( ${#CONNECTED[@]} == 0 )) && exit 0

has_monitor() {
    local m
    for m in "${CONNECTED[@]}"; do
        [[ "$m" == "$1" ]] && return 0
    done
    return 1
}

# Barra principal
if has_monitor "$PRIMARY"; then
    MAIN_MON="$PRIMARY"
else
    MAIN_MON="${CONNECTED[0]}"
fi
MONITOR="$MAIN_MON" polybar --reload main -c ~/.config/polybar/config.ini &
echo "Barra principal lanzada en $MAIN_MON"

# Barra secundaria SOLO en un monitor externo distinto al principal
SEC_MON=""
if [[ "$SECONDARY" != "$MAIN_MON" ]] && has_monitor "$SECONDARY"; then
    SEC_MON="$SECONDARY"
else
    for m in "${CONNECTED[@]}"; do
        if [[ "$m" != "$MAIN_MON" ]]; then
            SEC_MON="$m"
            break
        fi
    done
fi

if [[ -n "$SEC_MON" ]]; then
    MONITOR="$SEC_MON" polybar --reload secondary -c ~/.config/polybar/config.ini &
    echo "Barra secundaria lanzada en $SEC_MON"
fi

echo "Polybar iniciado correctamente."