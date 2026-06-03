#!/usr/bin/env python3
from __future__ import annotations

import argparse
from pathlib import Path

from PIL import Image


ROOT = Path(__file__).resolve().parents[1]
DEFAULT_SOURCE = ROOT / "assets" / "source" / "Gemini_Generated_Image_pihcgypihcgypihc.png"
DEFAULT_OUTPUT = ROOT / "assets" / "mecha_unit_xf01" / "player"

ROWS = {
    "front": {"x": 47, "y": 234, "step_x": 195, "tile_w": 184, "tile_h": 190, "count": 7},
    "side": {"x": 47, "y": 469, "step_x": 195, "tile_w": 184, "tile_h": 179, "count": 14},
    "back": {"x": 47, "y": 689, "step_x": 195, "tile_w": 184, "tile_h": 182, "count": 14},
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

    mask = [[False for _x in range(tile.width)] for _y in range(tile.height)]
    seed_min_x, seed_min_y = tile.width, tile.height
    seed_max_x, seed_max_y = -1, -1
    for y in range(tile.height):
        for x in range(tile.width):
            r, g, b, a = pixels[x, y]
            value = max(r, g, b)
            saturation = value - min(r, g, b)
            is_sprite = saturation > 24 or value < 66
            is_border = r < 12 and g < 14 and b < 18
            # Labels are bright/white and live near the tile edges; keep the mech's
            # cyan/orange highlights and dark armor, but ignore preview text.
            is_label = r > 150 and g > 150 and b > 150
            if a == 0 or not is_sprite or is_border or is_label:
                pixels[x, y] = (r, g, b, 0)
                continue
            mask[y][x] = True
            if saturation > 32 and value > 45:
                seed_min_x = min(seed_min_x, x)
                seed_min_y = min(seed_min_y, y)
                seed_max_x = max(seed_max_x, x)
                seed_max_y = max(seed_max_y, y)

    if seed_max_x >= seed_min_x and seed_max_y >= seed_min_y:
        margin = 24
        keep_min_x = max(0, seed_min_x - margin)
        keep_min_y = max(0, seed_min_y - margin)
        keep_max_x = min(tile.width - 1, seed_max_x + margin)
        keep_max_y = min(tile.height - 1, seed_max_y + margin)
        for y in range(tile.height):
            for x in range(tile.width):
                if x < keep_min_x or x > keep_max_x or y < keep_min_y or y > keep_max_y:
                    mask[y][x] = False
                    r, g, b, a = pixels[x, y]
                    pixels[x, y] = (r, g, b, 0)

    bounds = largest_component_bounds(mask)
    if bounds is None:
        return Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    min_x, min_y, max_x, max_y = bounds
    if max_x < min_x or max_y < min_y:
        return Image.new("RGBA", (64, 64), (0, 0, 0, 0))

    sprite = tile.crop((min_x, min_y, max_x + 1, max_y + 1))
    out = Image.new("RGBA", (sprite.width + padding * 2, sprite.height + padding * 2), (0, 0, 0, 0))
    out.alpha_composite(sprite, (padding, padding))
    return out


def largest_component_bounds(mask: list[list[bool]]) -> tuple[int, int, int, int] | None:
    height = len(mask)
    width = len(mask[0]) if height > 0 else 0
    seen = [[False for _x in range(width)] for _y in range(height)]
    best: tuple[int, int, int, int, int] | None = None

    for start_y in range(height):
        for start_x in range(width):
            if not mask[start_y][start_x] or seen[start_y][start_x]:
                continue
            stack = [(start_x, start_y)]
            seen[start_y][start_x] = True
            count = 0
            min_x = max_x = start_x
            min_y = max_y = start_y
            while stack:
                x, y = stack.pop()
                count += 1
                min_x = min(min_x, x)
                min_y = min(min_y, y)
                max_x = max(max_x, x)
                max_y = max(max_y, y)
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if nx < 0 or ny < 0 or nx >= width or ny >= height:
                        continue
                    if seen[ny][nx] or not mask[ny][nx]:
                        continue
                    seen[ny][nx] = True
                    stack.append((nx, ny))
            if best is None or count > best[0]:
                best = (count, min_x, min_y, max_x, max_y)

    if best is None:
        return None
    _count, min_x, min_y, max_x, max_y = best
    return min_x, min_y, max_x, max_y


def extract(source: Path, output: Path, padding: int) -> None:
    sheet = Image.open(source).convert("RGBA")
    output.mkdir(parents=True, exist_ok=True)

    for row_name, row in ROWS.items():
        row_dir = output / row_name
        row_dir.mkdir(parents=True, exist_ok=True)
        for index in range(row["count"]):
            x = row["x"] + index * row["step_x"]
            y = row["y"]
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
