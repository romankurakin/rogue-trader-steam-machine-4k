#!/usr/bin/env bash
# Make the release package.
#
# Usage: tools/package.sh <native DLL>
#   <native DLL>  EnhancedGraphics_Native.dll from the EnhancedGraphics_Native artifact of the build workflow.
#
# Run tools/build-managed.sh first. The output is out/rogue-trader-steam-machine-4k.tar.gz.
# The package has the same folders as this repository: the scripts are in install/,
# and the mod is in install/mod/EnhancedGraphics/.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MANAGED="$ROOT/out/EnhancedGraphics"
NAME=rogue-trader-steam-machine-4k

if [ $# -ne 1 ]; then
  sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//' >&2
  exit 2
fi

[ -f "$1" ] || { echo "File not found: $1" >&2; exit 1; }
for file in EnhancedGraphics.dll Info.json; do
  [ -f "$MANAGED/$file" ] || { echo "$MANAGED/$file is missing. Run tools/build-managed.sh first." >&2; exit 1; }
done

staging="$(mktemp -d)"
trap 'rm -rf "$staging"' EXIT
package="$staging/$NAME"

mkdir -p "$package/install/mod/EnhancedGraphics"
cp "$ROOT/README.md" "$ROOT/LICENSE" "$package/"
cp -R "$ROOT/docs" "$package/docs"
for file in install.sh uninstall.sh lib.sh deps.env optiscaler-overrides.ini game-settings.ini; do
  cp "$ROOT/install/$file" "$package/install/"
done
chmod +x "$package/install/install.sh" "$package/install/uninstall.sh"
cp "$MANAGED/EnhancedGraphics.dll" "$MANAGED/Info.json" "$1" "$package/install/mod/EnhancedGraphics/"

# Do not put the owner and the extended file attributes of this computer into the package.
if tar --version | grep -q bsdtar; then
  tar -C "$staging" --uid 0 --gid 0 --no-xattrs --no-mac-metadata -czf "$ROOT/out/$NAME.tar.gz" "$NAME"
else
  tar -C "$staging" --owner=0 --group=0 -czf "$ROOT/out/$NAME.tar.gz" "$NAME"
fi
echo "Wrote out/$NAME.tar.gz."
