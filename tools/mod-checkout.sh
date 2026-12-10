#!/usr/bin/env bash
# Get the upstream mod source at the pinned commit and apply our patch.
# The result is mod/work/. Use it to build the mod or to change the patch.
#
# Usage: tools/mod-checkout.sh [--force] [--sdk]
#   --force  Remove mod/work/ first. This deletes changes that you did not export.
#   --sdk    Also get the NVIDIA DLSS SDK headers and libraries (for the native build).
# shellcheck source-path=SCRIPTDIR
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../mod/upstream.env
source "$ROOT/mod/upstream.env"
WORK="$ROOT/mod/work"
PATCH="$ROOT/mod/patches/enhancedgraphics.patch"
BASE_REF=refs/upstream/base

force=0
sdk=0
for arg in "$@"; do
  case "$arg" in
    --force) force=1 ;;
    --sdk) sdk=1 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

if [ -e "$WORK" ]; then
  if [ "$force" -ne 1 ]; then
    echo "mod/work/ exists. Use --force to remove it." >&2
    exit 1
  fi
  rm -rf "$WORK"
fi

git init -q "$WORK"
git -C "$WORK" remote add upstream "$UPSTREAM_URL"
git -C "$WORK" fetch -q --depth 1 upstream "$UPSTREAM_COMMIT"
git -C "$WORK" update-ref "$BASE_REF" FETCH_HEAD
git -C "$WORK" -c advice.detachedHead=false checkout -q "$BASE_REF"

if [ -s "$PATCH" ]; then
  git -C "$WORK" apply --whitespace=nowarn "$PATCH"
  echo "Applied $(basename "$PATCH")."
fi

if [ "$sdk" -eq 1 ]; then
  # Get only the headers and the x64 import libraries of the SDK commit that upstream pins.
  sdk_commit="$(git -C "$WORK" ls-tree "$BASE_REF" Native/ext/dlss | awk '{print $3}')"
  sdk_url="$(git -C "$WORK" config -f .gitmodules submodule.Native/ext/dlss.url)"
  sdk_dir="$WORK/Native/ext/dlss"
  rm -rf "$sdk_dir"
  git init -q "$sdk_dir"
  git -C "$sdk_dir" remote add origin "$sdk_url"
  # MSYS_NO_PATHCONV stops Git Bash on Windows from changing the patterns into Windows paths.
  (cd "$sdk_dir" && MSYS_NO_PATHCONV=1 git sparse-checkout set --no-cone /include/ /lib/Windows_x86_64/x64/)
  git -C "$sdk_dir" fetch -q --depth 1 --filter=blob:none origin "$sdk_commit"
  git -C "$sdk_dir" -c advice.detachedHead=false checkout -q FETCH_HEAD
  echo "Got DLSS SDK $sdk_commit."
fi

echo "Mod source is in mod/work/."
