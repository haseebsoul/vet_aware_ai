"""CI-only: recreate asset directories declared in pubspec.yaml.

The GitHub branch is missing binary assets (connector snapshot push is
UTF-8-only; see docs/HUMAN_ASSISTANCE_REQUIRED.md), so a fresh CI
checkout lacks assets/images/pets, products, sounds and the Manrope
font files, and `flutter analyze` fails with
asset_directory_does_not_exist before any code is checked.

This creates the declared directories (with .gitkeep) and, only when a
declared font file is absent, copies a font shipped with the Flutter
SDK as a compile-only placeholder — the same pattern as
tool/ci/firebase_options.dart. It never overwrites a real asset, so
once the binaries are pushed this step is a no-op. Golden/image tests
still require the real binaries; nothing here weakens them.
"""
import os
import shutil
import subprocess
import sys

DIRS = [
    "assets/images",
    "assets/images/pets",
    "assets/images/products",
    "assets/sounds",
    "assets/fonts",
]
FONTS = [
    "Manrope-Regular.ttf",
    "Manrope-Medium.ttf",
    "Manrope-SemiBold.ttf",
    "Manrope-Bold.ttf",
    "Manrope-ExtraBold.ttf",
]


def flutter_root():
    root = os.environ.get("FLUTTER_ROOT")
    if root:
        return root
    exe = shutil.which("flutter")
    if exe:
        return os.path.dirname(os.path.dirname(os.path.realpath(exe)))
    return None


def placeholder_font():
    root = flutter_root()
    if not root:
        return None
    candidates = [
        "bin/cache/artifacts/material_fonts/RobotoCondensed-Regular.ttf",
        "bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf",
    ]
    for rel in candidates:
        path = os.path.join(root, rel)
        if os.path.exists(path):
            return path
    return None


def main():
    for d in DIRS:
        os.makedirs(d, exist_ok=True)
        keep = os.path.join(d, ".gitkeep")
        if not os.path.exists(keep):
            open(keep, "a").close()
    missing = [f for f in FONTS if not os.path.exists(os.path.join("assets/fonts", f))]
    if missing:
        src = placeholder_font()
        if not src:
            print(f"Missing fonts {missing} and no SDK placeholder font found", file=sys.stderr)
            return 1
        for f in missing:
            shutil.copyfile(src, os.path.join("assets/fonts", f))
            print(f"CI placeholder font for assets/fonts/{f} (real binary pending push)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
