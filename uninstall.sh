#!/usr/bin/env bash
# Removes the bogdy command and menu entry. With --purge also deletes the prefix,
# which holds your saves, the launcher's game versions and the shader cache.
set -euo pipefail

CONF_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/bybogdy-linux"
BOGDY_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/bybogdy-linux"
# shellcheck disable=SC1091
[ -f "$CONF_DIR/bogdy.conf" ] && . "$CONF_DIR/bogdy.conf"

rm -f "$HOME/.local/bin/bogdy" "${XDG_DATA_HOME:-$HOME/.local/share}/applications/bybogdy-launcher.desktop"
echo "removed the bogdy command and menu entry"

if [ "${1:-}" = --purge ]; then
  read -r -p "Delete $BOGDY_HOME including saves and shader cache? [y/N] " a
  if [ "$a" = y ] || [ "$a" = Y ]; then
    rm -rf "$BOGDY_HOME" "$CONF_DIR"
    echo "deleted $BOGDY_HOME and $CONF_DIR"
  fi
else
  echo "kept $BOGDY_HOME (saves, prefix); run with --purge to delete it"
fi
