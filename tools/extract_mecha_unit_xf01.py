#!/usr/bin/env python3
from __future__ import annotations

import argparse
from pathlib import Path

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
DEFAULT_SOURCE = ROOT / "assets" / "source" / "Gemini_Generated_Image_pihcgypihcgypihc.png"
DEFAULT_OUTPUT = ROOT / "assets" / "mecha_unit_xf01" / "player"

ROWS = {
    "front": {"x": 34, "y": 170, "step_x": 142, "step_y": 0, "tile_w": 134, "tile_h": 138, "count": 7},
    "side": {"x": 34, "y": 341, "step_x": 142, "step_y": 0, "tile_w": 134, "tile_h": 130, "count": 14},
    "back": {"x": 34, "y": 501, "step_x": 142, "step_y": 0, "tile_w": 134, "tile_h": 132, "count": 14},
}


def crop_sprite(tile: Image.Image, padding: int) -> Image.Image:
    tile = tile.convert("RGBA")
    pixels = tile.load()
    bg_samples = [
        tile.getpixel((2, 2)),
        tile.getpixel((tile.width - 3, 2)),
        tile.getpixel((2, tile.height - 3)),
        tile.getpixel((tile.width - 3, tile.height - 3)),
    ]
    bg = tuple(sum(sample[i] for sample in bg_samples) // len(bg_samples) for i in range(3))

    min_x, min_y = tile.width, tile.height
    max_x, max_y = -1, -1
    for y in range(tile.height):
        for x in range(tile.width):
            r, g, b, a = pixels[x, y]
            delta = abs(r - bg[0]) + abs(g - bg[1]) + abs(b - bg[2])
            if a == 0 or delta < 34:
                pixels[x, y] = (r, g, b, 0)
                continue
            min_x = min(min_x, x)
            min_y = min(min_y, y)
            max_x = max(max_x, x)
            max_y = max(max_y, y)

    if max_x < min_x or max_y < min_y:
        return Image.new("RGBA", (64, 64), (0, 0, 0, 0))

    sprite = tile.crop((min_x, min_y, max_x + 1, max_y + 1))
    out = Image.new("RGBA", (sprite.width + padding * 2, sprite.height + padding * 2), (0, 0, 0, 0))
    out.alpha_composite(sprite, (padding, padding))
    return out


def extract(source: Path, output: Path, padding: int) -> None:
    sheet = Image.open(source).convert("RGBA")
    output.mkdir(parents=True, exist_ok=True)

    for row_name, row in ROWS.items():
        row_dir = output / row_name
        row_dir.mkdir(parents=True, exist_ok=True)
        for index in range(row["count"]):
            x = row["x"] + index * row["step_x"]
            y = row["y"] + index * row["step_y"]
            tile = sheet.crop((x, y, x + row["tile_w"], y + row["tile_h"]))
            sprite = crop_sprite(tile, padding)
            sprite.save(row_dir / f"{index:02d}.png")


def main() -> None:
    parser = argparse.ArgumentParser(description="Extract usable transparent sprites from the XF01 preview sheet.")
    parser.add_argument("--source", type=Path, default=DEFAULT_SOURCE)
    parser.add_argument("--output", type=Path, default=DEFAULT_OUTPUT)
    parser.add_argument("--padding", type=int, default=4)
    args = parser.parse_args()

    if not args.source.exists():
        raise SystemExit(f"Source image not found: {args.source}")
    extract(args.source, args.output, args.padding)
    print(f"Extracted XF01 player sprites to {args.output}")


if __name__ == "__main__":
    main()
