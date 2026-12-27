#!/usr/bin/env python3
"""Verify bundled assets referenced from Dart code.

Checks:
1. Every 'assets/...' string literal in lib/ points at an existing file.
2. Every referenced file sits in a directory declared in pubspec.yaml
   (Flutter asset directories are not recursive).
3. The 50 demo-pet photos in lib/data/demo_catalog.dart are present,
   unique paths, and unique by MD5 (also vs. every other bundled image).
4. No reference to the removed duplicate pet_hero.jpg remains.
5. Reports any remaining duplicate MD5 groups under assets/images/.

Exit code 0 = all hard checks passed (known intentional duplicate
name pairs are reported as warnings only).
"""
import hashlib
import pathlib
import re
import sys
from collections import defaultdict

ROOT = pathlib.Path(__file__).resolve().parent.parent

# Pre-existing intentional pairs: screen-specific name vs preset name.
KNOWN_DUPLICATES = {
    frozenset({"assets/images/kitten.jpg", "assets/images/pet_login.jpg"}),
    frozenset({"assets/images/rabbit.jpg", "assets/images/pet_signup.jpg"}),
}


def md5(path: pathlib.Path) -> str:
    return hashlib.md5(path.read_bytes()).hexdigest()


def main() -> int:
    failures = []

    # Declared asset directories from pubspec.yaml.
    pubspec = (ROOT / "pubspec.yaml").read_text()
    declared = re.findall(r"^\s*-\s+(assets/\S+/)\s*$", pubspec, re.M)
    print(f"declared asset dirs: {declared}")

    # 1+2+4: referenced assets exist and are declared.
    refs = set()
    for dart in sorted((ROOT / "lib").rglob("*.dart")):
        text = dart.read_text(errors="ignore")
        if "pet_hero.jpg" in text:
            failures.append(f"pet_hero.jpg reference remains in {dart.relative_to(ROOT)}")
        refs.update(re.findall(r"'(assets/[^']+)'", text))
    missing = [r for r in sorted(refs) if not (ROOT / r).is_file()]
    undeclared = [
        r
        for r in sorted(refs)
        if not any(r.rsplit("/", 1)[0] + "/" == d for d in declared)
    ]
    print(f"referenced assets in lib/: {len(refs)} unique")
    if missing:
        failures.append(f"missing referenced assets: {missing}")
    if undeclared:
        failures.append(f"referenced assets not in a declared pubspec dir: {undeclared}")

    # 3: demo pet photos distinct.
    catalog = (ROOT / "lib/data/demo_catalog.dart").read_text()
    pet_images = re.findall(r"'(assets/images/pets/pet_\d+\.jpg)'", catalog)
    print(f"demo pet images listed: {len(pet_images)}, unique paths: {len(set(pet_images))}")
    if len(pet_images) != 50 or len(set(pet_images)) != 50:
        failures.append("demo catalogue must list exactly 50 unique pet images")
    expected = [f"assets/images/pets/pet_{i:02d}.jpg" for i in range(1, 51)]
    if pet_images != expected:
        failures.append(f"demo pet images not pet_01..pet_50 in order: {pet_images}")

    # 5: duplicate hashes across all bundled images.
    by_hash = defaultdict(list)
    for img in sorted((ROOT / "assets/images").rglob("*")):
        if img.is_file() and img.suffix.lower() in {".jpg", ".jpeg", ".png"}:
            by_hash[md5(img)].append(str(img.relative_to(ROOT)))
    total = sum(len(v) for v in by_hash.values())
    print(f"bundled images hashed: {total}, unique hashes: {len(by_hash)}")
    pet_hashes = {md5(ROOT / p) for p in expected if (ROOT / p).is_file()}
    print(f"demo pet unique hashes: {len(pet_hashes)} / 50")
    if len(pet_hashes) != 50:
        failures.append("demo pet images are not all hash-distinct")
    for h, group in sorted(by_hash.items()):
        if len(group) > 1:
            label = "known" if frozenset(group) in KNOWN_DUPLICATES else "UNEXPECTED"
            print(f"duplicate [{label}] {h}: {group}")
            if label == "UNEXPECTED":
                failures.append(f"unexpected duplicate images: {group}")

    if failures:
        print("\nFAIL:")
        for f in failures:
            print(f"  - {f}")
        return 1
    print("\nOK: all referenced assets exist; 50 demo pet images distinct.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
