# Shared functions for install.sh and uninstall.sh. Do not run this file.
# shellcheck shell=bash
# The scripts that source this file use the variables that it sets.
# shellcheck disable=SC2034

APP_ID=2186680
GAME_NAME="Warhammer 40,000 Rogue Trader"
CACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/rogue-trader-steam-machine-4k"

die() {
  echo "Error: $*" >&2
  exit 1
}

# Find the game folder and the game data folder in the Proton prefix.
# Sets GAME_DIR, DATA_DIR, MOD_DIR, STATE_DIR and MANIFEST.
find_game_dirs() {
  if [ -z "${RT_GAME_DIR:-}" ]; then
    local steam="$HOME/.local/share/Steam"
    local libraries=("$steam")
    local vdf="$steam/steamapps/libraryfolders.vdf"
    if [ -f "$vdf" ]; then
      while IFS= read -r path; do libraries+=("$path"); done \
        < <(sed -n 's/^[[:space:]]*"path"[[:space:]]*"\(.*\)"[[:space:]]*$/\1/p' "$vdf")
    fi
    local library
    for library in "${libraries[@]}"; do
      if [ -f "$library/steamapps/common/$GAME_NAME/WH40KRT.exe" ]; then
        RT_GAME_DIR="$library/steamapps/common/$GAME_NAME"
        # Proton keeps the prefix in the same library as the game.
        RT_DATA_DIR="${RT_DATA_DIR:-$library/steamapps/compatdata/$APP_ID/pfx/drive_c/users/steamuser/AppData/LocalLow/Owlcat Games/Warhammer 40000 Rogue Trader}"
        break
      fi
    done
  fi

  [ -n "${RT_GAME_DIR:-}" ] && [ -f "$RT_GAME_DIR/WH40KRT.exe" ] || die "Cannot find the game. Set RT_GAME_DIR to the game folder."
  [ -n "${RT_DATA_DIR:-}" ] && [ -d "$RT_DATA_DIR" ] || die "Cannot find the game data. Start the game one time, or set RT_DATA_DIR."

  GAME_DIR="$RT_GAME_DIR"
  DATA_DIR="$RT_DATA_DIR"
  MOD_DIR="$DATA_DIR/UnityModManager/EnhancedGraphics"
  # The install keeps its records in the game folder: the list of files and the backups.
  STATE_DIR="$GAME_DIR/.rogue-trader-steam-machine-4k"
  MANIFEST="$STATE_DIR/files"
}

require_game_closed() {
  if pgrep -x WH40KRT.exe >/dev/null; then
    die "The game is open. Close the game, then try again."
  fi
}

# Download a file if it is not in the cache, then check its SHA-256.
download() {
  local url="$1" sha="$2" target="$3"
  if [ ! -f "$target" ] || ! echo "$sha  $target" | sha256sum -c --quiet - >/dev/null 2>&1; then
    echo "Downloading $(basename "$url")..."
    curl -fsSL --retry 3 -o "$target.part" "$url"
    mv "$target.part" "$target"
  fi
  echo "$sha  $target" | sha256sum -c --quiet - || die "The SHA-256 of $(basename "$url") is not correct."
}

# Extract a 7z archive. SteamOS has bsdtar. Other systems can use 7z.
extract_7z() {
  local archive="$1" target="$2"
  if command -v bsdtar >/dev/null; then
    bsdtar -xf "$archive" -C "$target"
  elif command -v 7z >/dev/null; then
    7z x -y -bd -o"$target" "$archive" >/dev/null
  else
    die "Cannot extract $archive. Install bsdtar or 7z."
  fi
}

# Write each key=value line of an overrides file into an INI file.
# The INI file has CRLF line ends. Each key must exist one time in it.
apply_ini_overrides() {
  local overrides="$1" ini="$2" key value
  while IFS='=' read -r key value; do
    case "$key" in ''|';'*) continue ;; esac
    [ "$(grep -c "^$key=" "$ini")" -eq 1 ] || die "The key $key is not in $(basename "$ini") one time."
    sed -i "s|^$key=[^\r]*|$key=$value|" "$ini"
  done < "$overrides"
}

# Keep a copy of a file in the state folder. Make the copy only one time.
backup() {
  local file="$1"
  mkdir -p "$STATE_DIR/backup"
  [ -e "$STATE_DIR/backup/$(basename "$file")" ] || cp -p "$file" "$STATE_DIR/backup/"
}

# Change the graphics settings of the game in general_settings.json.
#   game_settings set <settings file> <values file> <backup file>
#     Write each key=value line of the values file. Keep the old values in the backup file.
#   game_settings restore <settings file> <backup file>
#     Put back the old values. Remove the keys that did not exist before and the copy of the mod.
game_settings() {
  python3 - "$@" <<'EOF'
import json
import sys

mode, path = sys.argv[1], sys.argv[2]
with open(path, encoding="utf-8-sig") as f:
    data = json.load(f)


def find(node):
    """Find the object that has the graphics settings."""
    if isinstance(node, dict):
        if "settings.graphics.quality" in node:
            return node
        for value in node.values():
            found = find(value)
            if found is not None:
                return found
    return None


def parse(value):
    """A value in the values file is true, false, a number, text or text in quotes ("100" is text)."""
    if len(value) >= 2 and value[0] == value[-1] == '"':
        return value[1:-1]
    if value in ("true", "false"):
        return value == "true"
    for number in (int, float):
        try:
            return number(value)
        except ValueError:
            pass
    return value


graphics = find(data)
if graphics is None:
    sys.exit("No graphics settings in " + path)

if mode == "set":
    values = {}
    with open(sys.argv[3], encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if line and not line.startswith(";"):
                key, value = line.split("=", 1)
                values[key] = parse(value)
    with open(sys.argv[4], "w", encoding="utf-8") as f:
        json.dump({key: graphics.get(key) for key in values}, f, ensure_ascii=False, indent=1)
    graphics.update(values)
elif mode == "restore":
    with open(sys.argv[3], encoding="utf-8") as f:
        for key, value in json.load(f).items():
            if value is None:
                graphics.pop(key, None)
            else:
                graphics[key] = value
    # The mod keeps a copy of some graphics values in keys with this prefix.
    for key in [key for key in graphics if key.startswith("enhanced-graphics.")]:
        del graphics[key]
else:
    sys.exit("Unknown mode " + mode)

with open(path, "w", encoding="utf-8") as f:
    f.write(json.dumps(data, ensure_ascii=False, separators=(",", ":")))
EOF
}
