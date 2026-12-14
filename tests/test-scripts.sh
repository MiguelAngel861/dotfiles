#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPTS="$REPO_DIR/src/.config/i3/scripts"
TMP="$(mktemp -d)"
trap 'kill $(jobs -p) 2>/dev/null || true; rm -rf "$TMP"' EXIT

mkdir -p "$TMP/bin" "$TMP/run"
LOG="$TMP/calls.log"
VOL_FILE="$TMP/vol"
SRC_FILE="$TMP/src"
PIPE="$TMP/events"
mkfifo "$PIPE"

# Stubs aislados: nunca tocan audio, brillo, LEDs ni dunst reales
cat > "$TMP/bin/wpctl" <<EOF
#!/usr/bin/env bash
echo "wpctl \$*" >> "$LOG"
case "\$1" in
  get-volume)
    [[ -n "\${MOCK_DELAY:-}" ]] && sleep "\$MOCK_DELAY"
    [[ "\$2" == "@DEFAULT_AUDIO_SOURCE@" ]] && cat "$SRC_FILE" || cat "$VOL_FILE"
    ;;
  set-volume)
    cur=\$(awk '{print int(\$2*100+0.5)}' "$VOL_FILE")
    if [[ "\$*" =~ ([0-9]+)%\+ ]]; then
      cur=\$((cur + BASH_REMATCH[1]))
      (( cur > 100 )) && cur=100
    elif [[ "\$*" =~ ([0-9]+)%- ]]; then
      cur=\$((cur - BASH_REMATCH[1]))
      (( cur < 0 )) && cur=0
    fi
    printf 'Volume: %d.%02d%s\n' \$((cur/100)) \$((cur%100)) "\${MOCK_MUTED_TAG:-}" > "$VOL_FILE"
    ;;
esac
EOF
cat > "$TMP/bin/brightnessctl" <<EOF
#!/usr/bin/env bash
echo "brightnessctl \$*" >> "$LOG"
[[ "\$*" == *"-m set 5%+"* ]] && echo "intel_backlight,backlight,516,55%,937"
[[ "\$*" == *"-m set 5%-"* ]] && echo "intel_backlight,backlight,422,45%,937"
exit 0
EOF
cat > "$TMP/bin/dunstify" <<EOF
#!/usr/bin/env bash
echo "dunstify \$*" >> "$LOG"
EOF
cat > "$TMP/bin/pactl" <<EOF
#!/usr/bin/env bash
case "\$1" in
  subscribe) exec cat "$PIPE" ;;
  *)
    echo "pactl \$*" >> "$LOG"
    ;;
esac
EOF
cat > "$TMP/bin/xrandr" <<EOF
#!/usr/bin/env bash
printf '%b' "\$MOCK_XRANDR"
EOF
cat > "$TMP/bin/polybar" <<EOF
#!/usr/bin/env bash
echo "polybar MONITOR=\$MONITOR \$*" >> "$LOG"
EOF
cat > "$TMP/bin/pkill" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
cat > "$TMP/bin/pgrep" <<'EOF'
#!/usr/bin/env bash
exit 1
EOF
cat > "$TMP/bin/rofi" <<EOF
#!/usr/bin/env bash
echo "rofi \$*" >> "$LOG"
printf '%s\n' "\${MOCK_ROFI:-}"
EOF
cat > "$TMP/bin/betterlockscreen" <<EOF
#!/usr/bin/env bash
echo "betterlockscreen \$*" >> "$LOG"
EOF
cat > "$TMP/bin/uptime" <<'EOF'
#!/usr/bin/env bash
echo "up 2 hours, 5 minutes"
EOF
chmod +x "$TMP/bin/"*

export PATH="$TMP/bin:$PATH"
export XDG_RUNTIME_DIR="$TMP/run"

assert_grep() { grep -q -- "$1" "$LOG" || { echo "FAIL: esperado '$1' en:"; cat "$LOG"; exit 1; }; }
assert_not_grep() { ! grep -q -- "$1" "$LOG" || { echo "FAIL: no esperaba '$1' en:"; cat "$LOG"; exit 1; }; }

# 1. Sintaxis de todos los scripts
bash -n "$REPO_DIR/install.sh" \
  "$REPO_DIR/src/.config/polybar/launch.sh" \
  "$REPO_DIR/src/.config/rofi/scripts/powermenu.sh" \
  "$SCRIPTS"/*.sh

# 2. audiomute-toggle.sh (octal 0.08 -> 8% y estado MUTED)
echo "Volume: 0.08" > "$VOL_FILE"; : > "$LOG"
"$SCRIPTS/audiomute-toggle.sh"
sleep 0.1
assert_grep "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"
assert_grep "dunstify .*int:value:8 .*8%"

echo "Volume: 1.00 [MUTED]" > "$VOL_FILE"; : > "$LOG"
"$SCRIPTS/audiomute-toggle.sh"
sleep 0.1
assert_grep "dunstify .*Muteado"

# 3. micmute-toggle.sh
echo "Volume: 1.00 [MUTED]" > "$SRC_FILE"; : > "$LOG"
"$SCRIPTS/micmute-toggle.sh"
sleep 0.1
assert_grep "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"
assert_grep "dunstify .*Muteado"

# 4. volume-control.sh + volume-daemon.sh (arg inválido, tope 100%, ráfaga coalescida, fallback)
! "$SCRIPTS/volume-control.sh" bad 2>/dev/null

# Fallback sin daemon
echo "Volume: 0.50" > "$VOL_FILE"; : > "$LOG"
"$SCRIPTS/volume-control.sh" up
assert_grep "wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 2%+"

# Con daemon activo: tope 100% y ráfaga coalescida
I3SOCK="" "$SCRIPTS/volume-daemon.sh" &
VDPID=$!
sleep 0.1

echo "Volume: 1.00" > "$VOL_FILE"; : > "$LOG"
"$SCRIPTS/volume-control.sh" up
sleep 0.15
assert_grep "wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 2%+"
assert_grep "dunstify .*int:value:100 .*100%"

echo "Volume: 0.50" > "$VOL_FILE"; : > "$LOG"
for _ in $(seq 1 10); do "$SCRIPTS/volume-control.sh" up; done
sleep 0.35
notif_count=$(grep -c "^dunstify " "$LOG")
last_notif=$(grep "^dunstify " "$LOG" | tail -n1)
(( notif_count < 10 )) || { echo "FAIL: ráfaga sin coalescer ($notif_count)"; exit 1; }
[[ "$last_notif" == *"int:value:70"*"70%"* ]] || { echo "FAIL: último valor '$last_notif'"; exit 1; }
kill "$VDPID" 2>/dev/null || true
wait "$VDPID" 2>/dev/null || true

# 5. brightness-control.sh (1 solo brightnessctl y porcentaje correcto)
! "$SCRIPTS/brightness-control.sh" bad 2>/dev/null
: > "$LOG"
"$SCRIPTS/brightness-control.sh" up
sleep 0.1
[ "$(grep -c "^brightnessctl " "$LOG")" -eq 1 ] || { echo "FAIL: >1 brightnessctl"; exit 1; }
assert_grep "dunstify .*int:value:55 .*55%"

# 6. sync-audio-leds.sh (reemplazo de instancia previa, filtrado de eventos)
echo "Volume: 0.50 [MUTED]" > "$VOL_FILE"
echo "Volume: 1.00 [MUTED]" > "$SRC_FILE"
exec 3<>"$PIPE"
"$SCRIPTS/sync-audio-leds.sh" &
OLD_PID=$!
sleep 0.15
"$SCRIPTS/sync-audio-leds.sh" &
LED_PID=$!
sleep 0.2
! kill -0 "$OLD_PID" 2>/dev/null || { echo "FAIL: no reemplazó la instancia previa"; exit 1; }
: > "$LOG"
printf "Event 'change' on sink-input #7\nEvent 'change' on client #9\n" >&3
sleep 0.1
[ ! -s "$LOG" ] || { echo "FAIL: sync-audio-leds reaccionó a ruido"; cat "$LOG"; exit 1; }
printf "Event 'change' on source #4\n" >&3
sleep 0.1
assert_grep "wpctl get-volume @DEFAULT_AUDIO_SOURCE@"
assert_not_grep "@DEFAULT_AUDIO_SINK@"
kill "$LED_PID" 2>/dev/null || true
wait "$LED_PID" "$OLD_PID" 2>/dev/null || true
exec 3>&-

# 7. polybar/launch.sh (sin barra duplicada en solo HDMI-1 ni falso positivo eDP-2)
: > "$LOG"
MOCK_XRANDR="HDMI-1 connected 1920x1080+0+0\n" "$REPO_DIR/src/.config/polybar/launch.sh" >/dev/null
sleep 0.05
[ "$(wc -l < "$LOG")" -eq 1 ] || { echo "FAIL: launch.sh duplicó barra"; cat "$LOG"; exit 1; }

: > "$LOG"
MOCK_XRANDR="eDP-2 connected 1920x1080+0+0\n" "$REPO_DIR/src/.config/polybar/launch.sh" >/dev/null
sleep 0.05
[ "$(wc -l < "$LOG")" -eq 1 ] || { echo "FAIL: launch.sh confundió eDP-2 con DP-2"; cat "$LOG"; exit 1; }

: > "$LOG"
MOCK_XRANDR="eDP-1 connected 1920x1080+0+0\nDP-1 connected 2560x1440+1920+0\n" "$REPO_DIR/src/.config/polybar/launch.sh" >/dev/null
sleep 0.05
assert_grep "polybar MONITOR=eDP-1 --reload main"
assert_grep "polybar MONITOR=DP-1 --reload secondary"

# 8. powermenu.sh (bloquea con dimblur y sin -mesg en rofi_cmd)
: > "$LOG"
MOCK_ROFI="" "$REPO_DIR/src/.config/rofi/scripts/powermenu.sh"
assert_grep "betterlockscreen -l dimblur"
assert_not_grep "-mesg Uptime:"

# 9. install.sh (--help lista .config, -t sin argumento falla, --remove sin TARGET no falla, TARGET relativo no ensucia src/)
[[ "$("$REPO_DIR/install.sh" --help)" == *".config"* ]]
! "$REPO_DIR/install.sh" -t >/dev/null 2>&1
TARGET="$TMP/no-existe" "$REPO_DIR/install.sh" --remove >/dev/null
(cd "$TMP" && "$REPO_DIR/install.sh" -t ./rel-target >/dev/null && "$REPO_DIR/install.sh" --remove -t ./rel-target >/dev/null)
[[ ! -e "$REPO_DIR/src/rel-target" ]] || { echo "FAIL: install.sh creó directorio dentro de src/"; exit 1; }

# 10. resize-window.py (IPC stdlib, centrado multi-monitor y wmctrl)
cat > "$TMP/bin/wmctrl" <<EOF
#!/usr/bin/env bash
echo "wmctrl \$*" >> "$LOG"
EOF
chmod +x "$TMP/bin/wmctrl"
! "$SCRIPTS/resize-window.py" 50 >/dev/null 2>&1
: > "$LOG"
python3 - "$TMP/i3.sock" "$SCRIPTS/resize-window.py" "$LOG" <<'PYEOF'
import json, os, socket, struct, subprocess, sys, threading

sock_path, script, log_path = sys.argv[1:4]
cmds = []
tree = {
    "type": "root",
    "nodes": [
        {"type": "output", "name": "eDP-1", "rect": {"x": 0, "y": 0, "width": 1920, "height": 1080}, "nodes": []},
        {
            "type": "output",
            "name": "DP-2",
            "rect": {"x": 1920, "y": 0, "width": 2560, "height": 1440},
            "nodes": [
                {"id": 99, "window": 0x1A2B, "marks": ["__resize_target"], "focused": False, "nodes": [], "floating_nodes": []},
                {"id": 100, "window": 0x2B3C, "marks": [], "focused": True, "nodes": [], "floating_nodes": []},
            ],
        },
    ],
}

srv = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
srv.bind(sock_path)
srv.listen(4)

def serve():
    for _ in range(2):
        conn, _ = srv.accept()
        with conn:
            while True:
                hdr = conn.recv(14)
                if not hdr:
                    break
                length, mtype = struct.unpack("II", hdr[6:14])
                payload = conn.recv(length).decode() if length else ""
                if mtype == 4:
                    resp = json.dumps(tree).encode()
                else:
                    cmds.append(payload)
                    resp = b'[{"success":true}]'
                conn.sendall(b"i3-ipc" + struct.pack("II", len(resp), mtype) + resp)

t = threading.Thread(target=serve, daemon=True)
t.start()
env = {**os.environ, "I3SOCK": sock_path}
subprocess.run([script, "50", "50", "__resize_target"], env=env, check=True)
subprocess.run([script, "50", "50"], env=env, check=True)
t.join(timeout=2)
srv.close()

# Monitor DP-2 (x=1920, 2560x1440) -> 50% = 1280x720, centrado en x=1920+640=2560, y=360
assert cmds[0] == '[con_id=99] resize set 1280 720, move position 2560 360, unmark "__resize_target"', cmds[0]
assert cmds[1] == '[con_id=100] resize set 1280 720, move position 2560 360', cmds[1]
log = open(log_path).read()
assert "wmctrl -i -r 0x1a2b -e 0,2560,360,1280,720" in log, log
assert "wmctrl -i -r 0x2b3c -e 0,2560,360,1280,720" in log, log
PYEOF

echo "OK: todos los scripts pasaron."
