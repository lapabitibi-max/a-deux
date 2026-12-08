#!/usr/bin/env python3
"""Icône de l'application (originale, dessinée par code) :
caméra de vlog néon, croissant de lune « minuit » et étoiles sur fond nuit violet.
Produit assets/app/icon.png (1024), les icônes Android adaptatives
(avant-plan / arrière-plan 432) et l'icône 192.
Usage : python3 tools/gen_app_icon.py
"""
import math, os
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.normpath(os.path.join(os.path.dirname(__file__), ".."))
OUT = os.path.join(ROOT, "assets", "app")
S = 2048  # sur-échantillonnage, réduit à la fin

PINK = (255, 98, 208)
VIOLET = (168, 60, 255)
GOLD = (255, 212, 92)
WHITE = (255, 255, 255)
INK = (42, 22, 74)


def background(size):
    img = Image.new("RGBA", (size, size))
    d = ImageDraw.Draw(img)
    top, bot = (74, 36, 150), (22, 10, 51)
    for y in range(size):
        t = y / size
        c = tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(3))
        d.line([(0, y), (size, y)], fill=c + (255,))
    # halo violet derrière le sujet
    glow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    r = size * 0.36
    cx, cy = size * 0.5, size * 0.56
    gd.ellipse([cx - r, cy - r, cx + r, cy + r], fill=VIOLET + (150,))
    glow = glow.filter(ImageFilter.GaussianBlur(size * 0.08))
    img.alpha_composite(glow)
    # étoiles
    import random
    rnd = random.Random(7)
    for _ in range(26):
        x, y = rnd.uniform(0.06, 0.94) * size, rnd.uniform(0.05, 0.5) * size
        rr = rnd.uniform(0.004, 0.009) * size
        d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=(255, 240, 200, rnd.randint(150, 255)))
    return img


def sparkle(d, cx, cy, r, col):
    pts = []
    for i in range(8):
        a = math.pi / 4 * i - math.pi / 2
        rr = r if i % 2 == 0 else r * 0.28
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    d.polygon(pts, fill=col)


def subject(size):
    """Caméra + lune + étincelles, centrés dans la zone sûre (66 %)."""
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    k = size / 2048.0
    # lune (croissant) en haut à droite, avec lueur
    moon = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    md = ImageDraw.Draw(moon)
    mx, my, mr = 1370 * k, 640 * k, 250 * k
    md.ellipse([mx - mr, my - mr, mx + mr, my + mr], fill=GOLD + (255,))
    md.ellipse([mx - mr + 120 * k, my - mr - 70 * k, mx + mr + 120 * k, my + mr - 70 * k], fill=(0, 0, 0, 0))
    mglow = moon.filter(ImageFilter.GaussianBlur(40 * k))
    img.alpha_composite(mglow)
    img.alpha_composite(moon)
    # néon rose : anneau
    ring = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    rd = ImageDraw.Draw(ring)
    rd.rounded_rectangle([430 * k, 830 * k, 1440 * k, 1530 * k], radius=150 * k, outline=PINK + (255,), width=int(60 * k))
    img.alpha_composite(ring.filter(ImageFilter.GaussianBlur(36 * k)))
    # corps de la caméra
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([470 * k, 870 * k, 1400 * k, 1490 * k], radius=130 * k, fill=WHITE)
    d.rounded_rectangle([470 * k, 1330 * k, 1400 * k, 1490 * k], radius=130 * k, fill=(233, 225, 255))
    # viseur
    d.polygon([(1400 * k, 1030 * k), (1640 * k, 900 * k), (1640 * k, 1460 * k), (1400 * k, 1330 * k)], fill=WHITE)
    d.rounded_rectangle([1560 * k, 900 * k, 1660 * k, 1460 * k], radius=40 * k, fill=WHITE)
    # objectif
    cx, cy = 935 * k, 1180 * k
    for r, col in [(250, INK), (190, (92, 52, 190)), (130, VIOLET), (70, (40, 18, 80))]:
        d.ellipse([cx - r * k, cy - r * k, cx + r * k, cy + r * k], fill=col)
    d.ellipse([cx - 120 * k, cy - 130 * k, cx - 40 * k, cy - 50 * k], fill=(255, 255, 255, 220))
    # voyant d'enregistrement
    d.ellipse([560 * k, 950 * k, 650 * k, 1040 * k], fill=(255, 76, 106))
    # étincelles
    sparkle(d, 470 * k, 700 * k, 110 * k, GOLD)
    sparkle(d, 1650 * k, 1640 * k, 80 * k, PINK)
    sparkle(d, 330 * k, 1560 * k, 60 * k, WHITE)
    return img


def rounded_mask(size, radius):
    m = Image.new("L", (size, size), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, size - 1, size - 1], radius=radius, fill=255)
    return m


def main():
    os.makedirs(OUT, exist_ok=True)
    bg = background(S)
    fg = subject(S)
    full = bg.copy()
    full.alpha_composite(fg)
    # icône principale (coins arrondis, comme sur les lanceurs)
    icon = full.copy()
    icon.putalpha(rounded_mask(S, int(S * 0.22)))
    icon.resize((1024, 1024), Image.LANCZOS).save(os.path.join(OUT, "icon.png"))
    full.resize((192, 192), Image.LANCZOS).save(os.path.join(OUT, "icon_192.png"))
    # adaptatives Android : 432 px, sujet dans la zone sûre centrale (66 %)
    pad = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    small = fg.resize((int(S * 0.78), int(S * 0.78)), Image.LANCZOS)
    o = (S - small.width) // 2
    pad.alpha_composite(small, (o, o))
    pad.resize((432, 432), Image.LANCZOS).save(os.path.join(OUT, "icon_foreground.png"))
    bg.resize((432, 432), Image.LANCZOS).save(os.path.join(OUT, "icon_background.png"))
    print("icônes écrites dans", OUT)


if __name__ == "__main__":
    main()
