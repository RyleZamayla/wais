#!/usr/bin/env python3
"""Mock iPhone home screens with the rendered WAIS widgets on them (tool/render_ios_widgets.sh makes
the renders). They are pictures of how the widgets are meant to look, not captures from a phone.

usage: mock_ios_home.py
  -> store_screenshots/ios/widgets/01_home_screen[_framed].png         a big phone (small widgets 170 pt)
     store_screenshots/ios/widgets/02_amounts_hidden[_framed].png      the same with amounts hidden
     store_screenshots/ios/widgets/03_small_phone.png                  a small phone (small widgets 141 pt)
"""
import os
from PIL import Image, ImageDraw, ImageFilter, ImageFont
import frame_shots as fs

fs.kind = "ios"
R = "store_screenshots/ios/widgets/renders"
OUT = "store_screenshots/ios/widgets"

# width and height in points, pixels per point, small widget size in points, and the file suffix of its render
BIG = dict(w=440, h=956, u=3, s=170, suffix="", gap=22, top=150, date=105, dock_y=796, dots_y=776, dock_h=98)
SMALL = dict(w=375, h=667, u=2, s=141, suffix="@141", gap=12, top=96, date=58, dock_y=570, dots_y=554, dock_h=80)


def wallpaper(W, H):
    img = Image.new("RGB", (W, H))
    d = ImageDraw.Draw(img)
    top, bot = (12, 20, 42), (6, 10, 22)
    for y in range(H):
        t = y / H
        d.line([(0, y), (W, y)], fill=tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(3)))
    blobs = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    b = ImageDraw.Draw(blobs)
    b.ellipse([-W * 0.3, H * 0.45, W * 0.9, H * 1.05], fill=(46, 196, 182, 120))
    b.ellipse([W * 0.35, H * 0.05, W * 1.4, H * 0.5], fill=(112, 96, 220, 110))
    b.ellipse([W * 0.1, -H * 0.12, W * 0.7, H * 0.18], fill=(255, 176, 74, 60))
    return Image.alpha_composite(img.convert("RGBA"), blobs.filter(ImageFilter.GaussianBlur(W / 7)))


def put(base, u, name, x, y, w, h):
    im = Image.open(f"{R}/{name}.png").convert("RGBA").resize((int(w * u), int(h * u)), Image.LANCZOS)
    sh = Image.new("RGBA", base.size, (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle([x * u, y * u + 3 * u, (x + w) * u, (y + h) * u + 3 * u], radius=22 * u, fill=(0, 0, 0, 120))
    base.alpha_composite(sh.filter(ImageFilter.GaussianBlur(6 * u)))
    base.alpha_composite(im, (int(x * u), int(y * u)))


def mock(dev, variant, path):
    u, s, gap, suf = dev["u"], dev["s"], dev["gap"], dev["suffix"]
    W, H = dev["w"] * u, dev["h"] * u
    base = wallpaper(W, H)
    d = ImageDraw.Draw(base)
    f = ImageFont.truetype("/System/Library/Fonts/Avenir Next.ttc", int(17 * u), index=5)
    d.text((W / 2, dev["date"] * u), "Thursday 26", font=f, fill=(255, 255, 255, 235), anchor="mm")
    sx = (dev["w"] - (2 * s + gap)) / 2
    y1 = dev["top"]
    put(base, u, f"today_{variant}{suf}", sx, y1, s, s)
    put(base, u, f"budget_{variant}{suf}", sx + s + gap, y1, s, s)
    put(base, u, f"goal_{variant}{suf}", sx, y1 + s + gap, s, s)
    put(base, u, f"quickadd{suf}", sx + s + gap, y1 + s + gap, s, s)
    put(base, u, f"budgetwide_{variant}{suf}", sx, y1 + 2 * (s + gap), 2 * s + gap, s)
    for i in range(3):
        c = 255 if i == 1 else 140
        x = W / 2 + (i - 1) * 9 * u
        d.ellipse([x - 2.5 * u, dev["dots_y"] * u - 2.5 * u, x + 2.5 * u, dev["dots_y"] * u + 2.5 * u], fill=(c, c, c, 200))
    dock = Image.new("RGBA", base.size, (0, 0, 0, 0))
    dd = ImageDraw.Draw(dock)
    dy = dev["dock_y"] * u
    dd.rounded_rectangle([8 * u, dy, W - 8 * u, dy + dev["dock_h"] * u], radius=30 * u, fill=(255, 255, 255, 56))
    icon = (dev["dock_h"] - 36) * u
    for i in range(4):
        cx = 8 * u + (i + 0.5) * (W - 16 * u) / 4
        dd.rounded_rectangle([cx - icon / 2, dy + 18 * u, cx + icon / 2, dy + 18 * u + icon], radius=13 * u, fill=(255, 255, 255, 70))
    base.alpha_composite(dock)
    base.convert("RGB").save(path)


mock(BIG, "sample", f"{OUT}/01_home_screen.png")
mock(BIG, "hidden", f"{OUT}/02_amounts_hidden.png")
mock(SMALL, "sample", f"{OUT}/03_small_phone.png")
for n in ("01_home_screen", "02_amounts_hidden"):
    fs.frame(f"{OUT}/{n}.png", canvas=(1290, 2796)).save(f"{OUT}/{n}_framed.png")
print("mock home screens written")
