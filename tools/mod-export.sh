#!/usr/bin/env bash
# Write all changes in mod/work/ to mod/patches/enhancedgraphics.patch.
# Run this after you change the mod source in mod/work/.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$ROOT/mod/work"
PATCH="$ROOT/mod/patches/enhancedgraphics.patch"

[ -d "$WORK/.git" ] || { echo "mod/work/ is missing. Run tools/mod-checkout.sh first." >&2; exit 1; }

# Include new files in the diff, but do not include the SDK or local build files.
git -C "$WORK" add --intent-to-add --all -- . ':(exclude)Native/ext' ':(exclude)GamePath.props' ':(exclude)Mod/GamePath.props'
git -C "$WORK" diff --binary --full-index refs/upstream/base -- . ':(exclude)Native/ext' > "$PATCH"
echo "Wrote mod/patches/$(basename "$PATCH") ($(wc -l < "$PATCH") lines)."
