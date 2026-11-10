"""Draws the WAIS app icon and writes every iOS and Android launcher size.

Run from the project root:  python3 tool/make_icons.py
The glyph shapes are the same fractions used in lib/core/widgets/wais_mark.dart.
"""
import json, os
from PIL import Image, ImageDraw

BG = (30, 49, 64)  # icon background: lighter than the app's navy so the edge shows on dark wallpapers
INK_NAVY = (15, 26, 36)
COLORS = [(255, 180, 84), (46, 196, 182), (61, 220, 151), (240, 100, 126)]
INK = INK_NAVY
SS = 4  # supersampling


def tile(d, ox, oy, t, part):
    color = COLORS[part]
    d.rounded_rectangle([ox, oy, ox + t, oy + t], radius=t * 0.26, fill=color)

    def R(l, tp, r, b): return [ox + l * t, oy + tp * t, ox + r * t, oy + b * t]
    def P(pts): return [(ox + x * t, oy + y * t) for x, y in pts]
    if part == 0:
        d.rounded_rectangle(R(.14, .30, .86, .80), radius=.10 * t, fill=INK)
        c, rad = (ox + .70 * t, oy + .55 * t), .06 * t
        d.ellipse([c[0] - rad, c[1] - rad, c[0] + rad, c[1] + rad], fill=color)
    elif part == 1:
        d.polygon(P([(.5, .14), (.88, .38), (.12, .38)]), fill=INK)
        for x in (.20, .44, .68):
            d.rectangle(R(x, .46, x + .12, .72), fill=INK)
        d.rectangle(R(.14, .78, .86, .86), fill=INK)
    elif part == 2:
        d.rectangle(R(.43, .16, .57, .52), fill=INK)
        d.polygon(P([(.25, .46), (.75, .46), (.5, .74)]), fill=INK)
        d.rectangle(R(.20, .80, .80, .88), fill=INK)
    else:
        d.rectangle(R(.20, .12, .80, .20), fill=INK)
        d.rectangle(R(.43, .48, .57, .84), fill=INK)
        d.polygon(P([(.25, .54), (.75, .54), (.5, .26)]), fill=INK)


def master(px=1024, margin=0.0):
    """Square icon, opaque (iOS rounds the corners itself). margin shrinks the mark for Android."""
    n = px * SS
    img = Image.new("RGB", (n, n), BG)
    d = ImageDraw.Draw(img)
    inner = n * (1 - 2 * margin)
    o = n * margin
    pad, gap = inner * 0.09, inner * 0.06
    t = (inner - 2 * pad - gap) / 2
    for i in range(4):
        tile(d, o + pad + (i % 2) * (t + gap), o + pad + (i // 2) * (t + gap), t, i)
    return img.resize((px, px), Image.LANCZOS)


ios = "ios/Runner/Assets.xcassets/AppIcon.appiconset"
big = master(1024)
with open(f"{ios}/Contents.json") as f:
    for im in json.load(f)["images"]:
        px = round(float(im["size"].split("x")[0]) * int(im["scale"].rstrip("x")))
        big.resize((px, px), Image.LANCZOS).save(f"{ios}/{im['filename']}")

android = master(1024, margin=0.06)
for folder, px in {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}.items():
    android.resize((px, px), Image.LANCZOS).save(f"android/app/src/main/res/mipmap-{folder}/ic_launcher.png")
print("icons written")
