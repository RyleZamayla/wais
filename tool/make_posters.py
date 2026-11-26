#!/usr/bin/env python3
"""Store posters: a headline, one line of support and the app in a phone, on a dark premium background.

usage: make_posters.py <android|ios>
Reads store_screenshots/<platform>/raw, writes store_screenshots/<platform>/posters.
Every claim here must be true of the app today (see README "Features" and "Things to know").
"""
import os, sys, random
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import frame_shots as fs

kind = sys.argv[1]
fs.kind = kind
W, H = (1080, 1920) if kind == "android" else (1290, 2796)
raw = f"store_screenshots/{kind}/raw"
out = f"store_screenshots/{kind}/posters"
os.makedirs(out, exist_ok=True)
for f in os.listdir(out):
    if f.endswith(".png"):
        os.remove(os.path.join(out, f))

NAVY_TOP, NAVY_BOT = (9, 14, 28), (20, 32, 52)
TEAL, AMBER, ROSE, WHITE, MUTED = (46, 196, 182), (255, 176, 74), (240, 98, 125), (255, 255, 255), (170, 182, 204)
U = W / 1080  # everything is sized for a 1080-wide poster and scaled


def font(size, idx):
    return ImageFont.truetype("/System/Library/Fonts/Avenir Next.ttc", int(size * U), index=idx)


HEAD, SUB, BRAND = lambda: font(86, 8), lambda: font(38, 5), lambda: font(34, 2)

# (screenshot, headline, words shown in colour, support line, glow colour)
POSTERS = [
    ("01_journal_days", "Know where every peso goes", ["every", "peso"], "A calm, clear diary of your money, one day at a time.", TEAL),
    ("10_new_transaction", "Do the maths right in the amount", ["maths"], "Type 120 + 45.50 and press =. No calculator app needed.", AMBER),
    ("04_insights", "See where it really goes", ["really"], "Charts by week, month, quarter or year, down to the category.", TEAL),
    ("03_journal_overview", "Tap a total to see what is behind it", ["Tap"], "Open any account group from Overview and see every expense in it.", ROSE),
    ("05_accounts", "Every account in one net worth", ["one", "net", "worth"], "Cash, banks, cards and loans together. Cards show when they are due.", TEAL),
    ("09_event", "Plan the big moments", ["big", "moments"], "Trips, birthdays and weddings get their own budget, even in another currency.", AMBER),
    ("07_goal_linked_to_account", "Savings goals that follow your savings", ["follow"], "Link a goal to an account and its progress keeps itself up to date.", TEAL),
    ("08_milestones", "Small wins build the habit", ["Small", "wins"], "Fifteen milestones, earned just by using the app. Plus a daily streak and a weekly recap.", AMBER),
    ("11_more", "Yours alone, on your phone", ["Yours", "alone"], "Your records stay on your device, behind a passcode or biometric lock.", ROSE),
    ("12_journal_dark", "Easy on the eyes, day or night", ["night"], "Light, dark or automatic, in the colour you choose.", TEAL),
    ("02_journal_calendar", "Your month at a glance", ["glance"], "A calendar of what you spent, with planned events one tap away.", AMBER),
    ("06_goals", "Aim for something you want", ["something"], "Set a target and a date, and see what to put aside each month.", TEAL),
]


def background(glow):
    base = Image.new("RGB", (W, H))
    px = ImageDraw.Draw(base)
    for y in range(H):
        t = y / H
        px.line([(0, y), (W, y)], fill=tuple(int(NAVY_TOP[i] + (NAVY_BOT[i] - NAVY_TOP[i]) * t) for i in range(3)))
    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.ellipse([W * 0.05, H * 0.42, W * 0.95, H * 1.05], fill=glow + (120,))
    d.ellipse([W * 0.55, -H * 0.10, W * 1.25, H * 0.20], fill=AMBER + (46,))
    layer = layer.filter(ImageFilter.GaussianBlur(170 * U))
    base = Image.alpha_composite(base.convert("RGBA"), layer)
    # fine grain keeps the gradient from banding
    rnd = random.Random(7)
    grain = Image.effect_noise((W, H), 9).convert("L").point(lambda v: 16 if v > 128 else 0)
    base.paste((255, 255, 255), mask=grain.point(lambda v: v // 3))
    return base


def wrap(d, text, f, width):
    lines, line = [], ""
    for w in text.split():
        t = (line + " " + w).strip()
        if d.textlength(t, font=f) <= width or not line:
            line = t
        else:
            lines.append(line)
            line = w
    lines.append(line)
    return lines


def draw_line(d, words, f, y, accent):
    space = d.textlength(" ", font=f)
    total = sum(d.textlength(w, font=f) for w in words) + space * (len(words) - 1)
    x = (W - total) / 2
    for w in words:
        clean = w.strip(".,")
        d.text((x, y), w, font=f, fill=accent if clean in ACCENT else WHITE)
        x += d.textlength(w, font=f) + space


mark = Image.open("ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png").convert("RGBA")

for i, (shot, head, accent_words, sub, glow) in enumerate(POSTERS, 1):
    ACCENT = set(accent_words)
    img = background(glow)
    d = ImageDraw.Draw(img)

    # brand line
    size = int(64 * U)
    m = mark.resize((size, size), Image.LANCZOS)
    mask = Image.new("L", (size, size), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, size - 1, size - 1], radius=int(size * 0.23), fill=255)
    bf = BRAND()
    label = "WAIS"
    bw = size + 18 * U + d.textlength(label, font=bf)
    bx, by = (W - bw) / 2, 92 * U
    img.paste(m, (int(bx), int(by)), mask)
    d.text((bx + size + 18 * U, by + size / 2), label, font=bf, fill=WHITE, anchor="lm")

    # headline
    hf = HEAD()
    y = 230 * U
    for ln in wrap(d, head, hf, W - 150 * U):
        draw_line(d, ln.split(), hf, y, glow if glow != ROSE else ROSE)
        y += 108 * U
    y += 34 * U
    sf = SUB()
    for ln in wrap(d, sub, sf, W - 230 * U):
        w = d.textlength(ln, font=sf)
        d.text(((W - w) / 2, y), ln, font=sf, fill=MUTED)
        y += 54 * U

    # the phone, bleeding off the bottom edge
    top = int(max(y + 60 * U, H * 0.285))
    body_h = int(H - top + 0.018 * H)
    pad = int(60 * U)
    pw = int(body_h * 0.62) + 2 * pad
    phone = fs.frame(os.path.join(raw, shot + ".png"), canvas=(pw, body_h + 2 * pad), transparent=True, margin=pad)
    # a soft shadow under the phone, then the phone
    sh = Image.new("RGBA", img.size, (0, 0, 0, 0))
    px0 = (W - pw) // 2
    ImageDraw.Draw(sh).rounded_rectangle([px0 + pad, top + pad + 30 * U, px0 + pw - pad, top + body_h + pad], radius=int(120 * U), fill=(0, 0, 0, 170))
    img = Image.alpha_composite(img, sh.filter(ImageFilter.GaussianBlur(40 * U)))
    img.alpha_composite(phone, (px0, top - pad))

    path = os.path.join(out, f"{i:02d}_{shot.split('_', 1)[1]}.png")
    img.convert("RGB").save(path, optimize=True)
    print("poster", path)
