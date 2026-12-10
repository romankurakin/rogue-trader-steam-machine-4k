#!/usr/bin/env bash
# Remove all that install.sh added, and put back the settings that it changed.
# Run this script when the game is closed.
# shellcheck source-path=SCRIPTDIR
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$HERE/lib.sh"

find_game_dirs
require_game_closed

[ -d "$STATE_DIR" ] || die "The mod is not installed (no $STATE_DIR)."

# 1. Remove the files from the game folder.
if [ -f "$MANIFEST" ]; then
  while IFS= read -r file; do
    [ -n "$file" ] && rm -f "$GAME_DIR/$file"
  done < "$MANIFEST"
fi
rmdir "$GAME_DIR/D3D12_Optiscaler" 2>/dev/null || true
rm -f "$GAME_DIR/OptiScaler.log"

# 2. Remove the mod.
rm -rf "$MOD_DIR"

# 3. Put back the mod manager settings.
if [ -f "$STATE_DIR/backup/Params.xml" ]; then
  cp -p "$STATE_DIR/backup/Params.xml" "$DATA_DIR/UnityModManager/Params.xml"
fi

# 4. Put back the graphics settings that install.sh changed. The other game settings stay as they are now.
settings="$DATA_DIR/general_settings.json"
if [ -f "$STATE_DIR/game-settings.json" ] && [ -f "$settings" ]; then
  game_settings restore "$settings" "$STATE_DIR/game-settings.json"
fi

rm -rf "$STATE_DIR"
echo "The mod is removed. You can keep the launch option: without dxgi.dll it has no effect."
