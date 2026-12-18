#!/usr/bin/env bash
# Abre o jogo "Ecos do Silêncio".
# Na primeira vez (ou sem a pasta .godot), importa os modelos antes de abrir.
set -e
cd "$(dirname "$0")"
GODOT="${GODOT:-$HOME/Downloads/Godot/Godot_v4.7.2-stable_linux.x86_64}"

if [ ! -f .godot/global_script_class_cache.cfg ] || [ ! -d .godot/imported ]; then
  echo "Preparando o projeto pela primeira vez (importando modelos)..."
  "$GODOT" --headless --path . --import >/dev/null 2>&1 || true
fi

exec "$GODOT" --path . "$@"
