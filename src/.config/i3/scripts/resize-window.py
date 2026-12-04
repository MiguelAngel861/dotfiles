#!/usr/bin/env python3
"""Redimensiona y centra una ventana de i3 al % del monitor donde está abierta.

Dependencias: wmctrl (opcional, para forzar tamaño sobre restricciones X11).
"""
import json
import os
import socket
import struct
import subprocess
import sys
import time

I3_MAGIC = b"i3-ipc"
IPC_RUN_COMMAND = 0
IPC_GET_TREE = 4
DEFAULT_RECT = {"x": 0, "y": 0, "width": 1920, "height": 1080}


def get_i3_socket_path():
    path = os.environ.get("I3SOCK")
    if path:
        return path
    return subprocess.check_output(["i3", "--get-socketpath"], text=True).strip()


def recv_exact(sock, size):
    buf = bytearray()
    while len(buf) < size:
        chunk = sock.recv(size - len(buf))
        if not chunk:
            raise ConnectionError("Conexión cerrada por i3 IPC")
        buf += chunk
    return buf


def ipc_call(sock, msg_type, payload=""):
    data = payload.encode("utf-8")
    sock.sendall(I3_MAGIC + struct.pack("II", len(data), msg_type) + data)
    header = recv_exact(sock, 14)
    length, _ = struct.unpack("II", header[6:14])
    return json.loads(recv_exact(sock, length))


def find_target(node, target_mark, output_rect=None):
    if node.get("type") == "output" and node.get("name") != "__i3":
        output_rect = node.get("rect")

    window_id = node.get("window")
    if window_id is not None:
        matched = (
            target_mark in node.get("marks", ())
            if target_mark
            else bool(node.get("focused"))
        )
        if matched:
            return node["id"], window_id, output_rect or DEFAULT_RECT

    for child in (*node.get("nodes", ()), *node.get("floating_nodes", ())):
        found = find_target(child, target_mark, output_rect)
        if found:
            return found
    return None


def force_resize_x11(window_id, width, height, x, y):
    try:
        subprocess.run(
            ["wmctrl", "-i", "-r", hex(window_id), "-e", f"0,{x},{y},{width},{height}"],
            check=False,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
    except FileNotFoundError:
        pass


def main():
    try:
        if len(sys.argv) not in (3, 4):
            raise ValueError
        width_pct = int(sys.argv[1])
        height_pct = int(sys.argv[2])
    except ValueError:
        print("Uso: resize-window.py <ancho_%> <alto_%> [marca_i3]", file=sys.stderr)
        sys.exit(1)

    target_mark = sys.argv[3] if len(sys.argv) == 4 else None

    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as sock:
        sock.connect(get_i3_socket_path())

        found = find_target(ipc_call(sock, IPC_GET_TREE), target_mark)
        if not found and target_mark:
            # Pequeño reintento por si el árbol aún no reflejó el mark.
            time.sleep(0.02)
            found = find_target(ipc_call(sock, IPC_GET_TREE), target_mark)

        if not found:
            msg = f"No se encontró ventana con mark '{target_mark}'" if target_mark else "No hay ventana enfocada"
            print(msg, file=sys.stderr)
            sys.exit(1)

        con_id, window_id, rect = found
        new_w = rect["width"] * width_pct // 100
        new_h = rect["height"] * height_pct // 100
        pos_x = rect["x"] + (rect["width"] - new_w) // 2
        pos_y = rect["y"] + (rect["height"] - new_h) // 2

        commands = [
            f"resize set {new_w} {new_h}",
            f"move position {pos_x} {pos_y}",
        ]
        if target_mark:
            commands.append(f'unmark "{target_mark}"')

        ipc_call(sock, IPC_RUN_COMMAND, f"[con_id={con_id}] " + ", ".join(commands))

    force_resize_x11(window_id, new_w, new_h, pos_x, pos_y)


if __name__ == "__main__":
    main()