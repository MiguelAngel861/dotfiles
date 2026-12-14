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

if [[ "$ACTION" == "stow" ]]; then
  mkdir -p "$TARGET"
  TARGET="$(cd "$TARGET" && pwd)"
else
  if [[ ! -d "$TARGET" ]]; then
    echo "Nada que desvincular: $TARGET no existe."
    exit 0
  fi
  TARGET="$(cd "$TARGET" && pwd)"
fi

cd "$STOW_DIR"

# dotglob permite que carpetas ocultas (p.ej. .config) entren como paquetes.
shopt -s dotglob

for pkg in */; do
  pkg="${pkg%/}"

  if [[ "$pkg" == ".config" ]]; then
    # Stowea el contenido de src/.config dentro de $TARGET/.config/
    # para que los symlinks queden en ~/.config/<app> y no en ~/
    if [[ "$ACTION" == "stow" ]]; then
      mkdir -p "$TARGET/.config"
      echo ">> Stoweando .config -> $TARGET/.config..."
      stow --restow --dir="$STOW_DIR" --target="$TARGET/.config" ".config"
    else
      echo ">> Desvinculando .config de $TARGET/.config..."
      if [[ -d "$TARGET/.config" ]]; then
        stow --delete --dir="$STOW_DIR" --target="$TARGET/.config" ".config"
      fi
    fi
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
