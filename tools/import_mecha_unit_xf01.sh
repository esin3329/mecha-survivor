#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SOURCE="${1:-/mnt/c/Users/Jeon Huijun/Downloads/Gemini_Generated_Image_pihcgypihcgypihc.png}"
TARGET="$ROOT/assets/source/Gemini_Generated_Image_pihcgypihcgypihc.png"

if [[ ! -f "$SOURCE" ]]; then
  echo "Source image not found: $SOURCE" >&2
  echo "Pass the PNG path as the first argument." >&2
  exit 1
fi

mkdir -p "$(dirname "$TARGET")"
cp "$SOURCE" "$TARGET"
python3 "$ROOT/tools/extract_mecha_unit_xf01.py" --source "$TARGET"
