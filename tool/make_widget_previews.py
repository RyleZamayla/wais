#!/usr/bin/env python3
"""Cuts the four Android home-screen widgets out of a real screenshot and saves them as the
picture shown in the widget picker (android:previewImage).

Android 12+ draws the picker preview from the widget layout (android:previewLayout), but older
Android and many Huawei (EMUI / HarmonyOS) launchers ignore that and show only the app icon
unless a plain image is given. Re-run this if the widgets' look changes:

    python3 tool/make_widget_previews.py
"""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "store_screenshots/android/widgets/raw/01_small_light.png"
OUT = ROOT / "android/app/src/main/res/drawable-nodpi"

# (name, left, top, right, bottom) in the 1080 x 2400 screenshot.
WIDGETS = [
    ("widget_preview_today", 50, 93, 521, 645),
    ("widget_preview_budget", 560, 93, 1031, 645),
    ("widget_preview_goal", 50, 675, 521, 1227),
    ("widget_preview_quick_add", 560, 675, 776, 936),
]
RADIUS = 76  # a little over the widgets' corner radius in the screenshot, so no wallpaper shows at the corners
SCALE = 0.7  # the picker shows these small; keeps the files light
SS = 4  # supersampling for smooth corners


def rounded_mask(w, h, r):
    big = Image.new("L", (w * SS, h * SS), 0)
    ImageDraw.Draw(big).rounded_rectangle((0, 0, w * SS - 1, h * SS - 1), radius=r * SS, fill=255)
    return big.resize((w, h), Image.LANCZOS)


def main():
    shot = Image.open(SRC).convert("RGBA")
    OUT.mkdir(parents=True, exist_ok=True)
    for name, l, t, r, b in WIDGETS:
        crop = shot.crop((l + 1, t + 1, r - 1, b - 1))  # trim the edge pixels, which mix in the wallpaper
        crop.putalpha(rounded_mask(crop.width, crop.height, RADIUS))
        crop = crop.resize((round(crop.width * SCALE), round(crop.height * SCALE)), Image.LANCZOS)
        crop.save(OUT / f"{name}.png", optimize=True)
        print("wrote", OUT / f"{name}.png", crop.size)


if __name__ == "__main__":
    main()
