"""Draws the WAIS app icon (the zigzag W) and writes every launcher size.

Run from the project root:  python3 tool/make_icons.py
The W is four strokes, one per colour of the app's name (Wallet amber, Accounts teal, Income mint,
Spending rose). It zigzags down and up like money going out and coming in.
The same shape is drawn in lib/core/widgets/wais_mark.dart: keep the two in step.

Writes:  iOS AppIcon set, Android legacy mipmaps, the Android adaptive icon layers (foreground,
background, one-colour layer for themed icons), the 512 px Play Store icon, and store_assets/ with
the W on its own (colour and one-colour) for widgets and marketing.
"""
import json, os
from PIL import Image, ImageDraw, ImageFilter

BG = (30, 49, 64)  # lighter than the app's navy so the edge shows on dark wallpapers
COLORS = [(255, 180, 84), (46, 196, 182), (61, 220, 151), (240, 100, 126)]
GLOW = (46, 196, 182)
# Corners of the W as fractions of the icon, and the stroke width. The W is centred on the icon.
POINTS = [(0.17, 0.27), (0.335, 0.73), (0.5, 0.40), (0.665, 0.73), (0.83, 0.27)]
STROKE = 0.115
SS = 4  # supersampling


def draw_w(d, n, colors=None, scale=1.0):
    """The W on a square of side n; scale < 1 shrinks it towards the centre."""
    pts = [(n / 2 + (x - 0.5) * n * scale, n / 2 + (y - 0.5) * n * scale) for x, y in POINTS]
    w = STROKE * n * scale
    cols = colors or COLORS
    for i in range(4):
        (x0, y0), (x1, y1) = pts[i], pts[i + 1]
        # PIL's wide lines come out thinner than the round ends on a slant, so draw the stroke as a shape
        dx, dy = x1 - x0, y1 - y0
        ln = (dx * dx + dy * dy) ** 0.5
        nx, ny = -dy / ln * w / 2, dx / ln * w / 2
        d.polygon([(x0 + nx, y0 + ny), (x1 + nx, y1 + ny), (x1 - nx, y1 - ny), (x0 - nx, y0 - ny)], fill=cols[i])
        for x, y in ((x0, y0), (x1, y1)):
            d.ellipse([x - w / 2, y - w / 2, x + w / 2, y + w / 2], fill=cols[i])
    for i in range(1, 4):  # the joins take the colour of the stroke that goes on from them
        x, y = pts[i]
        d.ellipse([x - w / 2, y - w / 2, x + w / 2, y + w / 2], fill=cols[i])


def background(px):
    n = px * SS
    img = Image.new("RGBA", (n, n), BG + (255,))
    glow = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    r = n * 0.38
    ImageDraw.Draw(glow).ellipse([n * 0.5 - r, n * 0.55 - r, n * 0.5 + r, n * 0.55 + r], fill=GLOW + (60,))
    img = Image.alpha_composite(img, glow.filter(ImageFilter.GaussianBlur(r * 0.5)))
    return img.resize((px, px), Image.LANCZOS)


def w_only(px, colors=None, scale=1.0):
    n = px * SS
    img = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    draw_w(ImageDraw.Draw(img), n, colors, scale)
    return img.resize((px, px), Image.LANCZOS)


def master(px=1024, scale=1.0):
    """Square icon, opaque (iOS and Play round the corners themselves)."""
    img = background(px)
    img.alpha_composite(w_only(px, scale=scale))
    return img.convert("RGB")


def save(img, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path)


ios = "ios/Runner/Assets.xcassets/AppIcon.appiconset"
big = master(1024)
with open(f"{ios}/Contents.json") as f:
    for im in json.load(f)["images"]:
        px = round(float(im["size"].split("x")[0]) * int(im["scale"].rstrip("x")))
        big.resize((px, px), Image.LANCZOS).save(f"{ios}/{im['filename']}")

res = "android/app/src/main/res"
legacy = master(1024, scale=0.9)  # Android before 8 shows the picture as it is, so leave a little margin
for folder, px in {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}.items():
    legacy.resize((px, px), Image.LANCZOS).save(f"{res}/mipmap-{folder}/ic_launcher.png")

# Adaptive icon: a 108 dp canvas of which only the middle 66% is always visible, so the W stays inside it.
SAFE = 0.70
save(w_only(432, scale=SAFE), f"{res}/drawable-nodpi/ic_launcher_foreground.png")
save(background(432).convert("RGB"), f"{res}/drawable-nodpi/ic_launcher_background.png")
save(w_only(432, colors=[(0, 0, 0)] * 4, scale=SAFE), f"{res}/drawable-nodpi/ic_launcher_monochrome.png")
os.makedirs(f"{res}/mipmap-anydpi-v26", exist_ok=True)
with open(f"{res}/mipmap-anydpi-v26/ic_launcher.xml", "w") as f:
    f.write(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@drawable/ic_launcher_background" />\n'
        '    <foreground android:drawable="@drawable/ic_launcher_foreground" />\n'
        '    <monochrome android:drawable="@drawable/ic_launcher_monochrome" />\n'
        '</adaptive-icon>\n'
    )

# Store listing icon and the W on its own (widgets, posters).
save(master(512, scale=1.0), "store_assets/play_store_icon_512.png")
save(w_only(1024), "store_assets/mark_w_colour.png")
save(w_only(1024, colors=[(255, 255, 255)] * 4), "store_assets/mark_w_white.png")
print("icons written")
