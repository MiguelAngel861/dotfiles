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

Paquetes disponibles: $(ls -A "$STOW_DIR" | tr '\n' ' ')
EOF
  exit "${1:-0}"
}

ACTION="stow"
while [[ $# -gt 0 ]]; do
  case "$1" in
    -r|--remove) ACTION="unstow"; shift ;;
    -t|--target)
      [[ $# -ge 2 ]] || { echo "Error: $1 requiere un directorio." >&2; usage 1; }
      TARGET="$2"; shift 2 ;;
    -h|--help) usage 0 ;;
    *) echo "Opción desconocida: $1" >&2; usage 1 ;;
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

  if [[ "$pkg" == ".config" ]]; then
    # Cada app dentro de .config se stowea con target $TARGET/.config/
    # para que los symlinks queden en ~/.config/<app> y no en ~/
    mkdir -p "$TARGET/.config"
    for app in .config/*/; do
      app="${app%/}"
      appname="${app##*/}"
      if [[ "$ACTION" == "stow" ]]; then
        echo ">> Stoweando .config/$appname..."
        stow --restow --dir="$STOW_DIR/.config" --target="$TARGET/.config" "$appname"
      else
        echo ">> Desvinculando .config/$appname..."
        stow --delete --dir="$STOW_DIR/.config" --target="$TARGET/.config" "$appname"
      fi
    done
  else
    if [[ "$ACTION" == "stow" ]]; then
      echo ">> Stoweando $pkg..."
      stow --restow --dir="$STOW_DIR" --target="$TARGET" "$pkg"
    else
      echo ">> Desvinculando $pkg..."
      stow --delete --dir="$STOW_DIR" --target="$TARGET" "$pkg"
    fi
  fi
done

echo "Listo."
