#!/usr/bin/env python3
"""Generate one distinct catalog tile per store product.

Audit finding (2026-12-21): the 50 catalog products reused ~12 pet
photos, so many products shared the exact same image. Each product
now gets its own tile in assets/images/products/product_NN.jpg,
derived from a distinct credited Unsplash species photo (the same
pool as assets/images/pets/, see assets/images/CREDITS.md) with a
burgundy catalog band naming the category and species. No tile is
reused by another product, and no tile is byte-identical to a pet
photo. Rerun after changing the catalog seeds:

    python3 tool/make_product_tiles.py
"""
import re
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
CATALOG = ROOT / "lib/data/demo_catalog.dart"
OUT = ROOT / "assets/images/products"
FONT = ROOT / "assets/fonts/Manrope-Bold.ttf"

SPECIES_CYCLE = ["Dog", "Cat", "Dog", "Cat", "Bird",
                 "Rabbit", "Cat", "Dog", "Fish", "Reptile"]


def product_seeds():
    text = CATALOG.read_text()
    block = text.split("const _productSeeds")[1].split("];")[0]
    # Tuples are (name, category, species, price, image) possibly
    # wrapped across lines; names/categories/species are quoted.
    seeds = re.findall(
        r"\(\s*'([^']+)',\s*'([^']+)',\s*'([^']+)',\s*\d+,\s*'[^']+',?\s*\)"
        r"|\('([^']+)', '([^']+)', '([^']+)', \d+, '[^']+'\)",
        block,
    )
    out = []
    for groups in seeds:
        name, category, species = [g for g in groups if g][:3]
        out.append((name, category, species))
    assert len(out) == 50, f"expected 50 product seeds, got {len(out)}"
    return out


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    pool = {}  # species -> [pet image paths]
    for i in range(50):
        species = SPECIES_CYCLE[i % len(SPECIES_CYCLE)]
        pool.setdefault(species, []).append(
            ROOT / f"assets/images/pets/pet_{i + 1:02d}.jpg")
    used = set()
    mapping = []
    for idx, (name, category, species) in enumerate(product_seeds()):
        candidates = pool.get(species, []) if species != "All pets" else []
        source = next((p for p in candidates if p not in used), None)
        if source is None:  # any unused photo
            source = next(p for paths in pool.values() for p in paths
                          if p not in used)
        used.add(source)

        img = Image.open(source).convert("RGB")
        # Cover-crop to 800x600.
        scale = max(800 / img.width, 600 / img.height)
        img = img.resize((round(img.width * scale), round(img.height * scale)))
        left = (img.width - 800) // 2
        top = (img.height - 600) // 2
        img = img.crop((left, top, left + 800, top + 600))

        draw = ImageDraw.Draw(img, "RGBA")
        draw.rectangle([0, 600 - 92, 800, 600], fill=(120, 31, 42, 235))
        font = ImageFont.truetype(str(FONT), 34)
        small = ImageFont.truetype(str(FONT), 24)
        draw.text((28, 600 - 78), category.upper(), font=font,
                  fill=(255, 255, 255))
        draw.text((28, 600 - 38), f"For {species}", font=small,
                  fill=(255, 230, 225))
        # Catalog number chip, top-right: makes each tile visually unique.
        draw.rounded_rectangle([800 - 108, 20, 800 - 20, 64], radius=22,
                               fill=(248, 245, 240, 235))
        draw.text((800 - 92, 28), f"#{idx + 1:02d}", font=small,
                  fill=(120, 31, 42))

        dest = OUT / f"product_{idx + 1:02d}.jpg"
        img.save(dest, quality=82)
        mapping.append((idx + 1, name, source.name))
    for n, name, src in mapping:
        print(f"product_{n:02d}.jpg  {name}  <- pets/{src}")


if __name__ == "__main__":
    main()
