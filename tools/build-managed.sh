#!/usr/bin/env bash
# Build the C# part of the mod (EnhancedGraphics.dll).
#
# Usage: tools/build-managed.sh <game folder> <mod manager folder>
#   <game folder>         The Rogue Trader game folder, or a copy that has WH40KRT_Data/Managed/.
#   <mod manager folder>  The UnityModManager folder in the game data folder.
#                         It has UnityModManager.dll and dnlib.dll.
#
# You need the .NET SDK 8 or later. Run tools/mod-checkout.sh first.
# The output is out/EnhancedGraphics/EnhancedGraphics.dll and Info.json.
set -euo pipefail
shopt -s nullglob

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$ROOT/mod/work"
CACHE="$ROOT/.cache/managed"
OUT="$ROOT/out/EnhancedGraphics"

if [ $# -ne 2 ]; then
  sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//' >&2
  exit 2
fi

[ -d "$1" ] && [ -d "$2" ] || { echo "Folder not found: $1 or $2" >&2; exit 1; }
MANAGED="$(cd "$1" && pwd)/WH40KRT_Data/Managed"
UMM="$(cd "$2" && pwd)"
[ -f "$MANAGED/Code.dll" ] || { echo "No game assemblies in $MANAGED." >&2; exit 1; }
[ -f "$UMM/UnityModManager.dll" ] || { echo "No UnityModManager.dll in $UMM." >&2; exit 1; }
[ -f "$UMM/dnlib.dll" ] || { echo "No dnlib.dll in $UMM." >&2; exit 1; }
[ -d "$WORK/Mod" ] || { echo "mod/work/ is missing. Run tools/mod-checkout.sh first." >&2; exit 1; }
command -v dotnet >/dev/null || { echo "The .NET SDK (dotnet) is missing." >&2; exit 1; }

# 1. Make the game assemblies public. Do this again only when the game files change.
public_inputs=(
  "$MANAGED"/Unity*.dll "$MANAGED"/Kingmaker*.dll "$MANAGED"/Owlcat*.dll "$MANAGED"/RogueTrader*.dll
  "$MANAGED/Code.dll" "$MANAGED/LocalizationShared.dll" "$UMM/UnityModManager.dll"
)
stamp="$(cat "${public_inputs[@]}" | shasum | cut -c1-40)"
if [ "$(cat "$CACHE/public/.stamp" 2>/dev/null)" != "$stamp" ]; then
  dotnet build "$ROOT/tools/publicizer" -c Release -nologo -v quiet -o "$CACHE/publicizer" "-p:DnlibPath=$UMM/dnlib.dll"
  rm -rf "$CACHE/public"
  dotnet "$CACHE/publicizer/publicizer.dll" "$CACHE/public" "${public_inputs[@]}"
  echo "$stamp" > "$CACHE/public/.stamp"
fi

# 2. Tell Mono to skip access checks for the assemblies that the mod sees as public.
attrs="$CACHE/IgnoresAccessChecks.g.cs"
{
  for dll in "$CACHE"/public/*.dll; do
    name="$(basename "$dll" .dll)"
    echo "[assembly: System.Runtime.CompilerServices.IgnoresAccessChecksTo(\"$name\")]"
  done
  echo "namespace System.Runtime.CompilerServices {"
  echo "    [System.AttributeUsage(System.AttributeTargets.Assembly, AllowMultiple = true)]"
  echo "    internal sealed class IgnoresAccessChecksToAttribute : System.Attribute {"
  echo "        public IgnoresAccessChecksToAttribute(string assemblyName) { }"
  echo "    }"
  echo "}"
} > "$attrs"

# 3. Compile with the C# compiler of the newest installed SDK.
sdk_dir="$(dotnet --list-sdks | tail -1 | sed -E 's/^([^ ]+) \[(.*)\]$/\2\/\1/')"
csc="$sdk_dir/Roslyn/bincore/csc.dll"
[ -f "$csc" ] || { echo "No C# compiler at $csc." >&2; exit 1; }

refs=()
for dll in "$CACHE"/public/*.dll; do refs+=("-r:$dll"); done
for name in mscorlib System System.Core System.Xml netstandard 0Harmony Newtonsoft.Json UniRx ContextData StateHasher; do
  refs+=("-r:$MANAGED/$name.dll")
done
for dll in "$MANAGED"/Utility*.dll "$MANAGED"/Core.*.dll; do refs+=("-r:$dll"); done

sources=()
while IFS= read -r -d '' file; do sources+=("$file"); done < <(find "$WORK/Mod" -name '*.cs' -not -path '*/obj/*' -print0 | sort -z)

mkdir -p "$OUT"
dotnet "$csc" -nologo -noconfig -nostdlib+ -target:library -unsafe+ -langversion:latest -optimize+ \
  -debug:portable -deterministic+ -nowarn:CS0436,CS1701,CS1702 \
  "-out:$OUT/EnhancedGraphics.dll" "${refs[@]}" "${sources[@]}" "$attrs"
cp "$WORK/Mod/Info.json" "$OUT/Info.json"
echo "Built out/EnhancedGraphics/EnhancedGraphics.dll."
