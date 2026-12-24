"""Hand-drawn colour composition guides for the extension-card img2img trials."""
from pathlib import Path
import math
import random

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent
OUT = ROOT / 'guides'
OUT.mkdir(exist_ok=True)
W, H = 704, 760


def ss_canvas(bg):
    return Image.new('RGB', (W * 2, H * 2), bg)


def draw_gradient(im, top, bottom, y0=0, y1=H):
    d = ImageDraw.Draw(im)
    for y in range(y0 * 2, y1 * 2):
        t = (y - y0 * 2) / max(1, (y1 - y0) * 2 - 1)
        c = tuple(round(a + (b - a) * t) for a, b in zip(top, bottom))
        d.line((0, y, W * 2, y), fill=c)


def make_c13():
    rnd = random.Random(1313)
    im = ss_canvas((9, 17, 31))
    draw_gradient(im, (12, 23, 41), (28, 50, 71), 0, 610)
    # horizon haze / snow-mist band
    haze = Image.new('RGBA', (W * 2, H * 2), (0, 0, 0, 0))
    hd = ImageDraw.Draw(haze)
    for i in range(9):
        yy = (575 + i * 11) * 2
        hd.ellipse(((-130 + i * 30) * 2, yy, (840 - i * 50) * 2, yy + 36 * 2),
                   fill=(92, 125, 152, 22 + i * 2))
    haze = haze.filter(ImageFilter.GaussianBlur(18))
    im = Image.alpha_composite(im.convert('RGBA'), haze).convert('RGB')
    d = ImageDraw.Draw(im, 'RGBA')
    # full moon in the upper-left quadrant, with a soft halo
    cx, cy, r = 174, 172, 96
    for rr, a in [(178, 16), (150, 24), (126, 34)]:
        d.ellipse(((cx - rr) * 2, (cy - rr) * 2, (cx + rr) * 2, (cy + rr) * 2),
                  fill=(171, 207, 239, a))
    d.ellipse(((cx - r) * 2, (cy - r) * 2, (cx + r) * 2, (cy + r) * 2), fill=(215, 226, 231))
    d.ellipse(((cx - r + 8) * 2, (cy - r + 8) * 2, (cx + r - 14) * 2, (cy + r - 8) * 2),
              fill=(193, 210, 221))
    for _ in range(22):
        ax = rnd.gauss(cx, 35)
        ay = rnd.gauss(cy, 32)
        rad = rnd.uniform(5, 15)
        if (ax - cx) ** 2 + (ay - cy) ** 2 < (r - 18) ** 2:
            d.ellipse(((ax - rad) * 2, (ay - rad * .7) * 2, (ax + rad) * 2, (ay + rad * .7) * 2),
                      fill=(161, 186, 202, 95))
    # cottage / Shrieking Shack silhouette, far left under fog
    d.rectangle((18 * 2, 560 * 2, 150 * 2, 662 * 2), fill=(7, 15, 25, 240))
    d.polygon([(10 * 2, 562 * 2), (84 * 2, 505 * 2), (160 * 2, 562 * 2)], fill=(6, 13, 22, 245))
    d.polygon([(111 * 2, 523 * 2), (111 * 2, 488 * 2), (132 * 2, 488 * 2), (132 * 2, 544 * 2)], fill=(5, 11, 20))
    # broken leaning boards
    for bx, h, w in [(26, 110, 12), (54, 92, 15), (87, 120, 11), (126, 98, 14)]:
        d.line((bx * 2, 560 * 2, (bx + rnd.uniform(-18, 18)) * 2, (560 - h) * 2),
               fill=(4, 10, 18), width=w * 2)
    # gnarled tree silhouettes left and right
    def branch(x, y, length, ang, width, depth):
        if depth <= 0 or length < 6:
            return
        x2 = x + math.cos(ang) * length
        y2 = y + math.sin(ang) * length
        d.line((x * 2, y * 2, x2 * 2, y2 * 2), fill=(4, 9, 17), width=max(1, round(width)))
        for _ in range(2):
            branch(x2, y2, length * rnd.uniform(.55, .78), ang + rnd.uniform(-.72, .72),
                   max(1, width * .58), depth - 1)

    branch(32, 690, 150, -1.46, 22, 5)
    branch(4, 610, 105, -.92, 14, 4)
    branch(668, 690, 146, -1.70, 18, 5)
    branch(698, 530, 96, -2.28, 12, 4)
    # low drifting fog across the ground
    fog = Image.new('RGBA', (W * 2, H * 2), (0, 0, 0, 0))
    fd = ImageDraw.Draw(fog)
    for _ in range(26):
        fx = rnd.uniform(-100, 760) * 2
        fy = rnd.uniform(625, 725) * 2
        fw = rnd.uniform(80, 230) * 2
        fh = rnd.uniform(8, 27) * 2
        fd.ellipse((fx - fw / 2, fy - fh / 2, fx + fw / 2, fy + fh / 2),
                   fill=(130, 173, 199, rnd.randint(12, 34)))
    fog = fog.filter(ImageFilter.GaussianBlur(26))
    im = Image.alpha_composite(im.convert('RGBA'), fog).convert('RGB')
    d = ImageDraw.Draw(im, 'RGBA')
    # the werewolf (right of centre) - dark silhouette with an upward wolf head and raised claws
    wolf = (5, 10, 18, 255)
    # legs / haunches
    d.polygon([(p[0] * 2, p[1] * 2) for p in
               [(400, 510), (533, 487), (556, 594), (537, 686), (560, 760),
                (493, 760), (460, 659), (444, 578), (409, 760), (339, 760),
                (363, 646), (384, 574)]], fill=wolf)
    # torso / shoulders
    d.polygon([(p[0] * 2, p[1] * 2) for p in
               [(401, 322), (478, 308), (545, 338), (569, 414), (535, 504),
                (533, 512), (393, 521), (355, 438), (352, 367)]], fill=wolf)
    # left raised arm, claws towards moon
    d.polygon([(p[0] * 2, p[1] * 2) for p in
               [(393, 351), (324, 345), (278, 316), (254, 251), (246, 214),
                (269, 232), (276, 192), (304, 230), (317, 198), (332, 266),
                (365, 304), (410, 310)]], fill=wolf)
    # right arm, lifted with hooked claws
    d.polygon([(p[0] * 2, p[1] * 2) for p in
               [(521, 341), (571, 358), (622, 346), (651, 305), (637, 289),
                (668, 287), (639, 266), (660, 249), (616, 260), (597, 305),
                (545, 304)]], fill=wolf)
    # neck / head
    d.polygon([(p[0] * 2, p[1] * 2) for p in
               [(393, 343), (376, 294), (403, 259), (455, 189), (475, 166),
                (490, 208), (512, 219), (498, 265), (482, 311), (447, 342)]], fill=wolf)
    # ears
    d.polygon([(414 * 2, 226 * 2), (392 * 2, 159 * 2), (444 * 2, 196 * 2)], fill=wolf)
    d.polygon([(458 * 2, 193 * 2), (470 * 2, 148 * 2), (488 * 2, 208 * 2)], fill=wolf)
    # long muzzle pointing to the moon
    d.polygon([(442 * 2, 213 * 2), (375 * 2, 153 * 2), (305 * 2, 102 * 2),
               (287 * 2, 127 * 2), (339 * 2, 183 * 2), (383 * 2, 241 * 2)], fill=wolf)
    # lower jaw, open howling mouth
    d.polygon([(401 * 2, 253 * 2), (351 * 2, 212 * 2), (278 * 2, 175 * 2),
               (287 * 2, 201 * 2), (330 * 2, 233 * 2), (378 * 2, 274 * 2)], fill=wolf)
    # shaggy hackles along the back
    for i in range(15):
        bx = 497 + i * 4.7
        by = 286 + i * 10.5
        d.polygon([(bx * 2, (by - 11) * 2), ((bx + 24) * 2, (by + 12) * 2), (bx * 2, (by + 13) * 2)], fill=wolf)
    # teeth: just two cold pale notches in the open jaws
    for tx, ty, tw, th in [(321, 122, 4, 12), (311, 140, 4, 10), (348, 165, 4, 10),
                            (316, 197, 4, 9), (333, 208, 4, 8)]:
        d.polygon([(tx * 2, ty * 2), ((tx + tw) * 2, ty * 2), ((tx + tw / 2) * 2, (ty + th) * 2)],
                  fill=(196, 220, 230))
    # cool moon rim-light on the right contour
    for pts, w in [([(496, 277), (522, 327), (548, 384), (547, 424)], 5),
                   ([(469, 155), (480, 183), (492, 218)], 4),
                   ([(608, 264), (637, 248), (660, 248)], 3),
                   ([(509, 563), (535, 610), (543, 680)], 4)]:
        d.line([(x * 2, y * 2) for x, y in pts], fill=(97, 142, 174), width=w)
    # foreground darkening
    d.rectangle((0, 737 * 2, W * 2, H * 2), fill=(5, 10, 16, 200))
    im = im.resize((W, H), Image.Resampling.LANCZOS)
    im.save(OUT / 'C13-guide.png')


def make_c14():
    rnd = random.Random(1414)
    im = ss_canvas((75, 64, 54))
    draw_gradient(im, (55, 50, 47), (99, 86, 72), 0, 760)
    d = ImageDraw.Draw(im, 'RGBA')
    # rough old stone wall blocks
    for _ in range(58):
        x = rnd.randint(-30, 700)
        y = rnd.randint(-20, 560)
        w = rnd.randint(65, 170)
        h = rnd.randint(35, 85)
        c = rnd.choice([(126, 110, 92, 35), (48, 42, 39, 40), (111, 95, 79, 28)])
        d.rounded_rectangle((x * 2, y * 2, (x + w) * 2, (y + h) * 2), radius=8, fill=c)
    # distant warm stained-glass window, upper-right, deliberately soft
    win = Image.new('RGBA', (W * 2, H * 2), (0, 0, 0, 0))
    wd = ImageDraw.Draw(win)
    wx, wy, ww, wh = 474, 56, 148, 352
    wd.rounded_rectangle((wx * 2, wy * 2, (wx + ww) * 2, (wy + wh) * 2), radius=74 * 2,
                         fill=(225, 173, 87, 180))
    wd.pieslice(((wx - 45) * 2, (wy - 55) * 2, (wx + ww + 45) * 2, (wy + wh + 100) * 2),
                180, 360, fill=(244, 197, 112, 36))
    for gx in range(wx + 35, wx + ww - 20, 38):
        wd.line((gx * 2, wy * 2, gx * 2, (wy + wh) * 2), fill=(77, 55, 38, 225), width=5 * 2)
    for gy in range(wy + 92, wy + wh, 76):
        wd.line((wx * 2, gy * 2, (wx + ww) * 2, gy * 2), fill=(77, 55, 38, 225), width=5 * 2)
    wd.ellipse(((wx + 18) * 2, (wy + 20) * 2, (wx + ww - 18) * 2, (wy + 118) * 2),
               outline=(87, 61, 41, 220), width=6 * 2)
    win = win.filter(ImageFilter.GaussianBlur(11))
    im = Image.alpha_composite(im.convert('RGBA'), win).convert('RGB')
    # soft diffuse window glow
    glow = Image.new('RGBA', (W * 2, H * 2), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((230 * 2, 80 * 2, 670 * 2, 500 * 2), fill=(242, 187, 99, 30))
    glow = glow.filter(ImageFilter.GaussianBlur(70))
    im = Image.alpha_composite(im.convert('RGBA'), glow).convert('RGB')
    im = im.resize((W, H), Image.Resampling.LANCZOS).resize((W * 2, H * 2), Image.Resampling.LANCZOS)
    d = ImageDraw.Draw(im, 'RGBA')
    # old stone staircase in the lower half
    step_cols = [(72, 65, 58), (100, 88, 74), (83, 74, 64), (61, 55, 50), (42, 39, 37)]
    for i, (yy, col) in enumerate(zip([468, 526, 589, 660, 728], step_cols)):
        d.rectangle((0, yy * 2, W * 2, H * 2), fill=col + (255,))
        d.rectangle((0, yy * 2, W * 2, (yy + 9) * 2), fill=(142, 121, 93, 130))
        # worn cracks
        for _ in range(4):
            sx = rnd.randint(0, 700)
            d.line((sx * 2, yy * 2, (sx + rnd.randint(-40, 60)) * 2, (yy + rnd.randint(6, 22)) * 2),
                   fill=(24, 22, 21, 110), width=3)
    # ---- the single centred tabby cat ----
    fur, fur_dark, fur_mid = (168, 113, 61), (47, 32, 25), (108, 77, 52)
    cream, silver = (211, 197, 172), (170, 172, 179)
    # tail curling from the right haunch around its feet
    d.line([(428 * 2, 630 * 2), (469 * 2, 678 * 2), (441 * 2, 716 * 2),
            (339 * 2, 723 * 2), (241 * 2, 708 * 2), (196 * 2, 684 * 2)], fill=fur_dark, width=23 * 2)
    d.line([(428 * 2, 630 * 2), (461 * 2, 676 * 2), (435 * 2, 709 * 2),
            (335 * 2, 716 * 2), (244 * 2, 702 * 2)], fill=fur_mid, width=16 * 2)
    # haunch / seated body
    d.ellipse((221 * 2, 420 * 2, 457 * 2, 704 * 2), fill=fur)
    d.ellipse((239 * 2, 430 * 2, 430 * 2, 676 * 2), fill=(185, 127, 69))
    # pale belly patch
    d.ellipse((285 * 2, 448 * 2, 393 * 2, 656 * 2), fill=cream)
    # front legs and paws
    for lx in (310, 383):
        d.rounded_rectangle(((lx - 25) * 2, 490 * 2, (lx + 25) * 2, 704 * 2), radius=24 * 2, fill=fur)
        d.ellipse(((lx - 32) * 2, 681 * 2, (lx + 31) * 2, 723 * 2), fill=(190, 142, 92))
    # head, ears, cheeks
    d.ellipse((272 * 2, 264 * 2, 432 * 2, 408 * 2), fill=fur)
    d.polygon([(282 * 2, 306 * 2), (290 * 2, 210 * 2), (347 * 2, 271 * 2)], fill=fur)
    d.polygon([(424 * 2, 300 * 2), (417 * 2, 204 * 2), (358 * 2, 269 * 2)], fill=fur)
    d.polygon([(295 * 2, 295 * 2), (299 * 2, 234 * 2), (332 * 2, 276 * 2)], fill=(176, 113, 111))
    d.polygon([(410 * 2, 291 * 2), (409 * 2, 228 * 2), (374 * 2, 273 * 2)], fill=(176, 113, 111))
    # muzzle and chin
    d.ellipse((305 * 2, 337 * 2, 362 * 2, 401 * 2), fill=(221, 208, 184))
    d.ellipse((354 * 2, 337 * 2, 411 * 2, 401 * 2), fill=(221, 208, 184))
    d.polygon([(338 * 2, 354 * 2), (374 * 2, 354 * 2), (356 * 2, 375 * 2)], fill=(126, 74, 67))
    # eyes: sharp amber with vertical pupil
    for ex in (316, 390):
        d.ellipse(((ex - 20) * 2, 309 * 2, (ex + 20) * 2, 345 * 2), fill=(222, 180, 66))
        d.ellipse(((ex - 5) * 2, 312 * 2, (ex + 5) * 2, 342 * 2), fill=(19, 19, 17))
        d.ellipse(((ex - 14) * 2, 314 * 2, (ex - 9) * 2, 320 * 2), fill=(255, 249, 213))
    # forehead M stripes and cheek stripes
    for x in (301, 336, 369, 403):
        d.line((x * 2, 273 * 2, (x + (356 - x) * -.08) * 2, 307 * 2), fill=fur_dark, width=7 * 2)
    for side in (-1, 1):
        for j in range(3):
            d.line(((356 + side * 66) * 2, (324 + j * 12) * 2,
                    (356 + side * 87) * 2, (333 + j * 14) * 2), fill=fur_dark, width=5 * 2)
    # tabby stripes on body, arcs
    for j in range(7):
        yy = 441 + j * 29
        d.arc(((227 - j * 2) * 2, (yy - 32) * 2, (432 + j * 2) * 2, (yy + 45) * 2),
              184, 226, fill=fur_dark, width=7 * 2)
        d.arc(((246 - j * 2) * 2, (yy - 18) * 2, (433 + j * 2) * 2, (yy + 51) * 2),
              306, 351, fill=fur_dark, width=6 * 2)
    for j in range(5):
        yy = 524 + j * 31
        d.line((304 * 2, yy * 2, 333 * 2, (yy + 8) * 2), fill=fur_mid, width=6 * 2)
        d.line((361 * 2, (yy + 6) * 2, (391 + j % 2 * 4) * 2, yy * 2), fill=fur_mid, width=6 * 2)
    # whiskers
    for side in (-1, 1):
        for j in range(4):
            sx = 356 + side * 34
            sy = 370 + j * 5
            d.line((sx * 2, sy * 2, (sx + side * 81) * 2, (sy + (j - 1.5) * 14) * 2),
                   fill=(229, 225, 211), width=2)
    im = im.resize((W, H), Image.Resampling.LANCZOS)
    # ---- silver transformation dust orbiting the cat; drawn at final resolution ----
    dust = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    dd = ImageDraw.Draw(dust)
    for i in range(230):
        t = rnd.uniform(0, 2 * math.pi)
        rx, ry = rnd.uniform(160, 290), rnd.uniform(215, 330)
        x = 350 + math.cos(t) * rx + rnd.gauss(0, 12)
        y = 475 + math.sin(t) * ry + rnd.gauss(0, 14)
        if not (0 < x < W and 150 < y < H - 8):
            continue
        rr = rnd.choice([1, 1, 1, 2, 2, 3])
        col = rnd.choice([(224, 232, 244), (193, 205, 224), (251, 245, 220), (180, 194, 219)])
        dd.ellipse((x - rr, y - rr, x + rr, y + rr), fill=col + (rnd.randint(85, 215),))
        if rr >= 2 and i % 3 == 0:
            dd.line((x - 6, y, x + 6, y), fill=col + (130,), width=1)
            dd.line((x, y - 6, x, y + 6), fill=col + (130,), width=1)
    # a few wispy silver ribbons
    for off in (0, 23):
        pts = []
        for k in range(110):
            t = k / 109 * 2 * math.pi
            pts.append((350 + math.cos(t) * (210 + off * math.cos(3 * t)),
                        472 + math.sin(t) * (255 + off * math.sin(2 * t))))
        dd.line(pts, fill=(222, 232, 247, 52), width=2)
    dust = dust.filter(ImageFilter.GaussianBlur(.35))
    out = Image.alpha_composite(im.convert('RGBA'), dust).convert('RGB')
    out.save(OUT / 'C14-guide.png')


if __name__ == '__main__':
    make_c13()
    make_c14()
    print(OUT)
