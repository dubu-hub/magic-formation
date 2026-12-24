"""Add a controlled silver-transformation dust halo to the selected C14 illustration."""
from pathlib import Path
import math
import random
from PIL import Image, ImageDraw, ImageFilter

WORK = Path(r'E:\学家多酒\哈利波特')
SRC = WORK / 'output/imagegen/新卡构图试稿-02/C14guide-131342-d0.61.png'
OUT = WORK / '本地生图/新卡构图实验'
W, H = 704, 760


def make_layer(strength=1.0, seed=1414):
    rnd = random.Random(seed)
    dust = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    glow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    d, g = ImageDraw.Draw(dust), ImageDraw.Draw(glow)
    cx, cy = 350, 470
    # fine sparkling dust follows a slightly tilted orbit around the cat
    for i in range(260):
        t = rnd.uniform(0, 2 * math.pi)
        rx, ry = rnd.uniform(180, 286), rnd.uniform(215, 335)
        x = cx + math.cos(t) * rx + rnd.gauss(0, 7)
        y = cy + math.sin(t) * ry * .92 + math.cos(t) * 20 + rnd.gauss(0, 8)
        if not (6 < x < W - 6 and 165 < y < H - 6):
            continue
        # keep the eyes/muzzle clean
        if 278 < x < 430 and 250 < y < 400:
            continue
        rr = rnd.choice([.7, .8, 1, 1, 1.2, 1.5, 2.0, 2.4])
        col = rnd.choice([(232, 239, 249), (198, 214, 235), (252, 246, 224), (184, 204, 228)])
        alpha = int(rnd.randint(80, 205) * strength)
        d.ellipse((x - rr, y - rr, x + rr, y + rr), fill=col + (alpha,))
        if rr >= 1.5 and rnd.random() < .55:
            # small four-point glint
            arm = rr * rnd.uniform(2.5, 4.5)
            d.line((x - arm, y, x + arm, y), fill=col + (int(alpha * .7),), width=1)
            d.line((x, y - arm, x, y + arm), fill=col + (int(alpha * .7),), width=1)
        # soft bloom for a subset
        if i % 3 == 0:
            r = rnd.uniform(3, 8)
            g.ellipse((x - r, y - r, x + r, y + r), fill=(200, 220, 244, int(34 * strength)))
    # two delicate ethereal ribbons curling around body (no hard outlines)
    for idx, (rx, ry, ph) in enumerate([(215, 278, .15), (232, 262, 1.9)]):
        pts = []
        for k in range(90):
            t = .48 + k / 89 * 2.52
            xx = cx + math.cos(t) * rx * (1 + .055 * math.sin(3 * t + ph)) + 12 * math.sin(t * 2 + ph)
            yy = cy + math.sin(t) * ry + 20 * math.cos(t + ph)
            pts.append((xx, yy))
        g.line(pts, fill=(198, 222, 247, int(70 * strength)), width=2)
        if idx == 0:
            g.line([(px + 1, py - 1) for px, py in pts[10:70]], fill=(247, 250, 255, int(70 * strength)), width=1)
    glow = glow.filter(ImageFilter.GaussianBlur(5))
    dust = dust.filter(ImageFilter.GaussianBlur(.3))
    layer = Image.alpha_composite(glow, dust)
    return layer


def main():
    base = Image.open(SRC).convert('RGBA')
    for name, strength in [('light', .75), ('full', 1.0), ('rich', 1.3)]:
        layer = make_layer(strength)
        out = Image.alpha_composite(base, layer).convert('RGB')
        out.save(OUT / f'C14-with-dust-{name}.png')


if __name__ == '__main__':
    main()
