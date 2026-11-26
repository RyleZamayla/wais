#!/usr/bin/env python3
"""Puts raw app screenshots into a drawn phone body.

usage: frame_shots.py <android|ios> <raw_dir> <out_dir>

The raw shots are only the app's own screen, so a clock, signal and battery are drawn on top
(the usual look for store listings). The phone body, camera and buttons are drawn here too.
"""
import sys, os, glob
from PIL import Image, ImageDraw, ImageFont, ImageFilter

kind = "android"  # set by main(), or by tool/make_posters.py when it borrows frame()
CANVAS = (1080, 1920)
BG = (24, 28, 38)
SS = 2  # draw at double size, then shrink for smooth edges


def font(size, bold=False):
    for f in ("/System/Library/Fonts/SFNS.ttf", "/System/Library/Fonts/Helvetica.ttc", "/Library/Fonts/Arial.ttf"):
        if os.path.exists(f):
            try:
                return ImageFont.truetype(f, size)
            except Exception:
                pass
    return ImageFont.load_default()


def status_bar(img, dark, scale):
    d = ImageDraw.Draw(img)
    w, h = img.size
    col = (255, 255, 255) if dark else (20, 20, 24)
    f = font(int(h * 0.0145))
    if kind == "ios":
        d.text((w * 0.09, h * 0.022), "9:41", fill=col, font=font(int(h * 0.0165)))
        x = w * 0.80  # signal bars
        for i in range(4):
            bh = h * (0.004 + 0.0024 * i)
            d.rounded_rectangle([x + i * w * 0.018, h * 0.0335 - bh, x + i * w * 0.018 + w * 0.011, h * 0.0335], radius=2 * scale, fill=col)
        bx = w * 0.90  # battery
        d.rounded_rectangle([bx, h * 0.0255, bx + w * 0.058, h * 0.0345], radius=4 * scale, outline=col, width=2 * scale)
        d.rounded_rectangle([bx + 3 * scale, h * 0.0255 + 3 * scale, bx + w * 0.048, h * 0.0345 - 3 * scale], radius=2 * scale, fill=col)
    else:
        d.text((w * 0.07, h * 0.0135), "9:41", fill=col, font=f)
        x = w * 0.74
        for i in range(4):
            bh = h * (0.003 + 0.0017 * i)
            d.rectangle([x + i * w * 0.017, h * 0.0225 - bh, x + i * w * 0.017 + w * 0.01, h * 0.0225], fill=col)
        bx = w * 0.86
        d.rounded_rectangle([bx, h * 0.0145, bx + w * 0.045, h * 0.0235], radius=3 * scale, outline=col, width=2 * scale)
        d.rounded_rectangle([bx + 3 * scale, h * 0.0145 + 3 * scale, bx + w * 0.036, h * 0.0235 - 3 * scale], radius=2 * scale, fill=col)


def is_dark(img):
    px = img.convert("L").resize((1, 1)).getpixel((0, 0))
    top = img.crop((0, 0, img.width, 40)).convert("L").resize((1, 1)).getpixel((0, 0))
    return top < 90


def frame(path, canvas=None, transparent=False, margin=None, status=True):
    """The shot inside a phone body on [canvas]; with [transparent] there is no background or shadow."""
    shot = Image.open(path).convert("RGB")
    cw, ch = canvas or CANVAS
    # Phone size on the canvas
    margin_v = margin if margin is not None else int(ch * 0.04)
    bezel = int(cw * (0.022 if kind == "android" else 0.026))
    body_h = ch - 2 * margin_v
    sw0, sh0 = shot.size
    scr_h = body_h - 2 * bezel
    scr_w = int(scr_h * sw0 / sh0)
    body_w = scr_w + 2 * bezel
    if body_w > cw * 0.92:  # very wide screens: fit by width instead
        body_w = int(cw * 0.92)
        scr_w = body_w - 2 * bezel
        scr_h = int(scr_w * sh0 / sw0)
        body_h = scr_h + 2 * bezel
    x0 = (cw - body_w) // 2
    y0 = (ch - body_h) // 2
    S = SS
    layer = Image.new("RGBA", (cw * S, ch * S), (0, 0, 0, 0) if transparent else BG + (255,))
    d = ImageDraw.Draw(layer)

    body_r = int(body_w * (0.13 if kind == "ios" else 0.095)) * S
    scr_r = body_r - bezel * S + (2 * S if kind == "ios" else 0)
    scr_r = max(scr_r, 20 * S)

    # soft shadow
    sh = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle([(x0) * S, (y0 + 18) * S, (x0 + body_w) * S, (y0 + body_h + 18) * S], radius=body_r, fill=(0, 0, 0, 150))
    if not transparent:
        layer.alpha_composite(sh.filter(ImageFilter.GaussianBlur(26 * S)))
    d = ImageDraw.Draw(layer)

    # side buttons
    btn = (52, 56, 66) if kind == "android" else (70, 72, 80)
    bw = 7 * S
    if kind == "android":
        d.rounded_rectangle([(x0 + body_w) * S - 2 * S, (y0 + body_h * 0.22) * S, (x0 + body_w) * S + bw, (y0 + body_h * 0.30) * S], radius=3 * S, fill=btn)
        d.rounded_rectangle([(x0 + body_w) * S - 2 * S, (y0 + body_h * 0.34) * S, (x0 + body_w) * S + bw, (y0 + body_h * 0.46) * S], radius=3 * S, fill=btn)
    else:
        d.rounded_rectangle([x0 * S - bw, (y0 + body_h * 0.15) * S, x0 * S + 2 * S, (y0 + body_h * 0.185) * S], radius=3 * S, fill=btn)
        d.rounded_rectangle([x0 * S - bw, (y0 + body_h * 0.22) * S, x0 * S + 2 * S, (y0 + body_h * 0.285) * S], radius=3 * S, fill=btn)
        d.rounded_rectangle([x0 * S - bw, (y0 + body_h * 0.30) * S, x0 * S + 2 * S, (y0 + body_h * 0.365) * S], radius=3 * S, fill=btn)
        d.rounded_rectangle([(x0 + body_w) * S - 2 * S, (y0 + body_h * 0.25) * S, (x0 + body_w) * S + bw, (y0 + body_h * 0.36) * S], radius=3 * S, fill=btn)

    # body: metal rim, then black glass edge
    rim = (88, 92, 104) if kind == "android" else (150, 152, 158)
    d.rounded_rectangle([x0 * S, y0 * S, (x0 + body_w) * S, (y0 + body_h) * S], radius=body_r, fill=rim)
    d.rounded_rectangle([(x0 + 3) * S, (y0 + 3) * S, (x0 + body_w - 3) * S, (y0 + body_h - 3) * S], radius=body_r - 3 * S, fill=(8, 8, 10))

    # screen
    sx, sy = x0 + bezel, y0 + bezel
    scr = shot.resize((scr_w, scr_h), Image.LANCZOS).convert("RGBA")
    dark = is_dark(shot)
    over = scr.resize((scr_w * S, scr_h * S), Image.LANCZOS)
    if status:  # the app's own screen has no system bar; real device screenshots already do
        status_bar(over, dark, S)
    mask = Image.new("L", over.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, over.width - 1, over.height - 1], radius=scr_r, fill=255)
    layer.paste(over, (sx * S, sy * S), mask)
    d = ImageDraw.Draw(layer)

    # camera
    cx = (sx + scr_w / 2) * S
    if kind == "ios":
        iw, ih = scr_w * 0.28 * S, scr_w * 0.082 * S
        top = (sy + scr_w * 0.03) * S
        d.rounded_rectangle([cx - iw / 2, top, cx + iw / 2, top + ih], radius=ih / 2, fill=(0, 0, 0))
        d.ellipse([cx + iw / 2 - ih * 0.8, top + ih * 0.2, cx + iw / 2 - ih * 0.2, top + ih * 0.8], fill=(18, 20, 30))
    else:
        r = scr_w * 0.021 * S
        cy = (sy + scr_w * 0.04) * S
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(0, 0, 0))
        d.ellipse([cx - r * 0.45, cy - r * 0.45, cx + r * 0.45, cy + r * 0.45], fill=(16, 18, 32))

    # gesture bar
    gw = scr_w * 0.34 * S
    gy = (sy + scr_h - scr_w * 0.026) * S
    d.rounded_rectangle([cx - gw / 2, gy, cx + gw / 2, gy + 5 * S], radius=3 * S, fill=(235, 235, 240) if dark else (30, 30, 34))

    out = layer.resize((cw, ch), Image.LANCZOS)
    return out if transparent else out.convert("RGB")


def main():
    global kind, CANVAS
    kind, raw_dir, out_dir = sys.argv[1:4]
    CANVAS = (1080, 1920) if kind == "android" else (1290, 2796)  # Play wants 9:16; the iOS size is the 6.7" listing size
    os.makedirs(out_dir, exist_ok=True)
    for f in sorted(glob.glob(os.path.join(raw_dir, "*.png"))):
        out = os.path.join(out_dir, os.path.basename(f))
        frame(f).save(out, optimize=True)
        print("framed", out)


if __name__ == "__main__":
    main()
