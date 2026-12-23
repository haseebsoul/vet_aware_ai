"""CI-only fixtures for declared assets missing from the GitHub snapshot.

The repository's current remote branch is missing binary assets. This
script recreates declared directories and, only when files are absent,
copies an SDK font or generates short deterministic WAV tones so static
analysis and asset-presence tests can run. It never overwrites a real
asset.

These are NOT production brand assets or final notification sounds.
The Flutter CI workflow runs tests/build only and does not deploy its
generated web output. Replace the missing binaries with the real,
licensed assets before any release deployment. Screenshot typography
also remains provisional until the real Manrope files are committed.
"""
import math
import os
import shutil
import struct
import sys
import wave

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

# Original short tones used only to make a clean CI checkout testable while
# the real WAV files are absent from Git. Existing real files are untouched.
SOUNDS = [
    "tap.wav",
    "pop.wav",
    "success.wav",
    "error.wav",
    "chime.wav",
    "message.wav",
    "doctor_reply.wav",
    "ai_response.wav",
    "report_sent.wav",
    "report_received.wav",
    "appointment.wav",
    "appointment_request.wav",
    "appointment_confirmed.wav",
    "product_added.wav",
    "order.wav",
    "payment.wav",
    "security.wav",
]


def ensure_placeholder_sound(path, index):
    if os.path.exists(path):
        return
    sample_rate = 16000
    duration = 0.22
    frequency = 330 + (index * 47)
    frame_count = int(sample_rate * duration)
    with wave.open(path, "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(sample_rate)
        frames = bytearray()
        for frame in range(frame_count):
            fade = min(1.0, frame / 160, (frame_count - frame) / 160)
            sample = int(
                5200 * fade * math.sin(2 * math.pi * frequency * frame / sample_rate)
            )
            frames.extend(struct.pack("<h", sample))
        wav.writeframes(frames)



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
    for index, name in enumerate(SOUNDS):
        path = os.path.join("assets/sounds", name)
        if not os.path.exists(path):
            ensure_placeholder_sound(path, index)
            print(f"CI placeholder tone for {path} (real WAV pending push)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
