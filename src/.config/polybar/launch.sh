#!/bin/bash
# =============================================
# Polybar Launch Script - Multi-monitor (i3)
# =============================================

# Terminar instancias anteriores
killall -q polybar
while pgrep -u $UID -x polybar >/dev/null; do sleep 0.2; done

# Detectar monitores conectados
PRIMARY="eDP-1"          # Monitor de tu ThinkPad E560 (casi siempre este)
SECONDARY="DP-2"         # Cambia si tu HDMI se llama HDMI-1 o HDMI-2

# Obtener monitores activos con xrandr
CONNECTED=$(xrandr --query | grep " connected" | cut -d" " -f1)

echo "Monitores detectados: $CONNECTED"

# Lanzar barra principal
if echo "$CONNECTED" | grep -q "$PRIMARY"; then
    MONITOR=$PRIMARY polybar --reload main -c ~/.config/polybar/config.ini &
    echo "Barra principal lanzada en $PRIMARY"
else
    # Si no hay eDP-1, usar el primero que encuentre
    FIRST=$(echo "$CONNECTED" | head -n1)
    MONITOR=$FIRST polybar --reload main -c ~/.config/polybar/config.ini &
    echo "Barra principal lanzada en $FIRST (fallback)"
fi

# Lanzar barra secundaria SOLO si hay monitor externo
if echo "$CONNECTED" | grep -q "$SECONDARY"; then
    MONITOR=$SECONDARY polybar --reload secondary -c ~/.config/polybar/config.ini &
    echo "Barra secundaria lanzada en $SECONDARY"
elif echo "$CONNECTED" | grep -q "HDMI"; then
    # Fallback por si el nombre es HDMI-1 o HDMI-2
    HDMI_MON=$(echo "$CONNECTED" | grep -E "HDMI" | head -n1)
    if [ -n "$HDMI_MON" ]; then
        MONITOR=$HDMI_MON polybar --reload secondary -c ~/.config/polybar/config.ini  &
        echo "Barra secundaria lanzada en $HDMI_MON"
    fi
fi

echo "Polybar iniciado correctamente."