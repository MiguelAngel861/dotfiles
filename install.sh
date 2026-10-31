#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STOW_DIR="$REPO_DIR/src"
TARGET="${TARGET:-$HOME}"

usage() {
  cat <<EOF
Uso: ./install.sh [opciones]

Opciones:
  -r, --remove    Desvincula los paquetes (stow -D)
  -t, --target    Directorio destino (por defecto: \$HOME)
  -h, --help      Muestra esta ayuda

Paquetes disponibles: $(ls "$STOW_DIR" | tr '\n' ' ')
EOF
  exit 0
}

ACTION="stow"
while [[ $# -gt 0 ]]; do
  case "$1" in
    -r|--remove) ACTION="unstow"; shift ;;
    -t|--target) TARGET="$2"; shift 2 ;;
    -h|--help) usage ;;
    *) echo "Opción desconocida: $1" >&2; usage ;;
  esac
done

if ! command -v stow >/dev/null 2>&1; then
  echo "Error: GNU Stow no está instalado." >&2
  exit 1
fi

cd "$STOW_DIR"

# dotglob permite que carpetas ocultas (p.ej. .config) entren como paquetes.
shopt -s dotglob

for pkg in */; do
  pkg="${pkg%/}"
  if [[ "$ACTION" == "stow" ]]; then
    echo ">> Stoweando $pkg..."
    stow --restow --dir="$STOW_DIR" --target="$TARGET" "$pkg"
  else
    echo ">> Desvinculando $pkg..."
    stow --delete --dir="$STOW_DIR" --target="$TARGET" "$pkg"
  fi
done

echo "Listo."
