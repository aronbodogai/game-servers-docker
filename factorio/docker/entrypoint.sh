#!/usr/bin/env bash
set -euo pipefail

FACTORIO_BIN="/opt/factorio/bin/x64/factorio"
SAVES_DIR="/opt/factorio/saves"
MODS_DIR="/opt/factorio/mods"
DATA_DIR="/opt/factorio/data"
SERVER_SETTINGS="$DATA_DIR/server-settings.json"
MAP_GEN_SETTINGS="$DATA_DIR/map-gen-settings.json"

mkdir -p "$SAVES_DIR" "$MODS_DIR" "$DATA_DIR"

# Prefer a specific save if marked
SAVE_MARKER="$SAVES_DIR/.save_name.txt"
TARGET_SAVE=""
if [[ -f "$SAVE_MARKER" ]]; then
  name=$(tr -d '\r' < "$SAVE_MARKER")
  if [[ -n "$name" && -f "$SAVES_DIR/$name" ]]; then
    TARGET_SAVE="$SAVES_DIR/$name"
  fi
fi

if [[ -z "$TARGET_SAVE" ]]; then
  # If any save exists, start latest; else create a new one
  if compgen -G "$SAVES_DIR/*.zip" > /dev/null; then
    exec "$FACTORIO_BIN" --start-server-load-latest --server-settings "$SERVER_SETTINGS"
  else
    NEW_SAVE="$SAVES_DIR/_autogen.zip"
    if [[ -f "$MAP_GEN_SETTINGS" ]]; then
      "$FACTORIO_BIN" --map-gen-settings "$MAP_GEN_SETTINGS" --create "$NEW_SAVE"
    else
      "$FACTORIO_BIN" --create "$NEW_SAVE"
    fi
    exec "$FACTORIO_BIN" --start-server-load-latest --server-settings "$SERVER_SETTINGS"
  fi
else
  exec "$FACTORIO_BIN" --start-server "$TARGET_SAVE" --server-settings "$SERVER_SETTINGS"
fi
