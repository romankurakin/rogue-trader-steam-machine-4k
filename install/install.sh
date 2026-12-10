#!/usr/bin/env bash
# Install the EnhancedGraphics mod, OptiScaler and the NVIDIA DLSS runtime for Rogue Trader.
# Run this script on the Steam Machine (SteamOS, Proton) when the game is closed.
# To remove everything, run uninstall.sh.
#
# Environment variables (optional):
#   RT_GAME_DIR  The game folder. The default is the Steam library that has the game.
#   RT_DATA_DIR  The game data folder in the Proton prefix (it has UnityModManager/).
# shellcheck source-path=SCRIPTDIR
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$HERE/lib.sh"
# shellcheck source=deps.env
source "$HERE/deps.env"

find_game_dirs
require_game_closed

# These files go into the game folder. OptiScaler.dll goes in as dxgi.dll.
GAME_FILES=(
  dxgi.dll OptiScaler.ini nvngx.dll libxess.dll libxess_dx11.dll
  amd_fidelityfx_dx12.dll amd_fidelityfx_upscaler_dx12.dll D3D12_Optiscaler/D3D12Core.dll
)

# Stop before a change if something is not correct.
[ -d "$HERE/mod/EnhancedGraphics" ] || die "The mod files are missing in $HERE/mod/EnhancedGraphics."
[ -d "$DATA_DIR/UnityModManager" ] || die "No UnityModManager folder in the game data. Start the game one time, then try again."
[ -e "$STATE_DIR" ] && die "The mod is installed. To install again, run uninstall.sh first."
for file in "${GAME_FILES[@]}"; do
  [ -e "$GAME_DIR/$file" ] && die "The game folder has $file from a different install. Remove it first."
done
[ -e "$MOD_DIR" ] && die "The mod folder $MOD_DIR exists. Remove it first."
for tool in curl sha256sum python3; do
  command -v "$tool" >/dev/null || die "The tool $tool is missing."
done

# 1. Download OptiScaler and the NVIDIA DLSS runtime, and check them.
mkdir -p "$CACHE_DIR"
download "$OPTISCALER_URL" "$OPTISCALER_SHA256" "$CACHE_DIR/optiscaler.7z"
download "$NVNGX_URL" "$NVNGX_SHA256" "$CACHE_DIR/nvngx_dlss.dll"

staging="$(mktemp -d)"
trap 'rm -rf "$staging"' EXIT
extract_7z "$CACHE_DIR/optiscaler.7z" "$staging"

# 2. Copy the files into the game folder. Record each file, then uninstall.sh can remove it.
mkdir -p "$GAME_DIR/D3D12_Optiscaler" "$STATE_DIR"
: > "$MANIFEST"
install_game_file() {
  cp "$1" "$GAME_DIR/$2"
  echo "$2" >> "$MANIFEST"
}
install_game_file "$staging/OptiScaler.dll" dxgi.dll
install_game_file "$staging/OptiScaler.ini" OptiScaler.ini
for file in libxess.dll libxess_dx11.dll amd_fidelityfx_dx12.dll amd_fidelityfx_upscaler_dx12.dll; do
  install_game_file "$staging/$file" "$file"
done
install_game_file "$staging/D3D12_Optiscaler/D3D12Core.dll" D3D12_Optiscaler/D3D12Core.dll
install_game_file "$CACHE_DIR/nvngx_dlss.dll" nvngx.dll

# 3. Write our OptiScaler settings.
apply_ini_overrides "$HERE/optiscaler-overrides.ini" "$GAME_DIR/OptiScaler.ini"

# 4. Copy the mod into the Unity Mod Manager folder.
cp -R "$HERE/mod/EnhancedGraphics" "$MOD_DIR"

# 5. Set the mod manager hotkey to Ctrl+F10. The game turns the hotkey off by default.
params="$DATA_DIR/UnityModManager/Params.xml"
if [ -f "$params" ] && grep -q "<keyCode>None</keyCode>" "$params"; then
  backup "$params"
  sed -i "s#<keyCode>None</keyCode>#<keyCode>F10</keyCode>#; s#<modifiers>0</modifiers>#<modifiers>1</modifiers>#" "$params"
fi

# 6. Write the recommended graphics settings. uninstall.sh puts back the old values.
settings="$DATA_DIR/general_settings.json"
if [ -f "$settings" ]; then
  backup "$settings"
  game_settings set "$settings" "$HERE/game-settings.ini" "$STATE_DIR/game-settings.json"
else
  echo "No general_settings.json. Set the graphics settings in the game (see docs/settings.md)."
fi

cat <<'EOF'

The install is complete. Do these steps:
 1. In Steam, open Rogue Trader > Properties > General > Launch Options. Type:
      WINEDLLOVERRIDES="dxgi=n,b" %command%
 2. Start the game. The graphics settings give 30 fps at 3840x2160 with FSR 3.1 Balanced.
    To change the upscaler, use FSR version and FSR mode in Options > Graphics.
 3. Push Ctrl+F10 to see the status of the mod. Push Insert to open the OptiScaler menu.
EOF
