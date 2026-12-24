"""Build the original Honor Room entry icon and the 28 badge medallions.

Run from the Godot project root: python tools/build_honor_assets.py
Every output is deterministic and lives under assets/ui/.
"""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
UI = ROOT / "assets" / "ui"
DISPLAY = UI / "formation.ttf"

BADGES = [
    ("B01", "学院嘉奖", "胜", ""), ("B02", "学院嘉奖", "连", ""),
    ("B03", "学院嘉奖", "咒", ""), ("B04", "学院嘉奖", "兽", ""),
    ("B05", "学院嘉奖", "药", ""), ("B06", "学院嘉奖", "装", ""),
    ("B07", "学院嘉奖", "黑", ""), ("B08", "学院嘉奖", "伤", ""),
    ("B09", "学院嘉奖", "链", ""), ("B10", "学院嘉奖", "猫", ""),
    ("B11", "学院嘉奖", "盾", ""), ("B12", "学院嘉奖", "伴", ""),
    ("B13", "收藏嘉奖", "藏", ""), ("B14", "收藏嘉奖", "探", ""),
    ("B15", "收藏嘉奖", "传", ""), ("B16", "收藏嘉奖", "图", ""),
    ("B17", "收藏嘉奖", "档", ""), ("B18", "对角巷嘉奖", "金", ""),
    ("B19", "对角巷嘉奖", "购", ""), ("B20", "对角巷嘉奖", "包", ""),
    ("B21", "禁林试炼嘉奖", "林", ""), ("B22", "禁林试炼嘉奖", "行", ""),
    ("B23", "禁林试炼嘉奖", "王", ""), ("B24", "每日挑战嘉奖", "日", ""),
    ("B25", "每日挑战嘉奖", "达", ""),
    ("M01", "梅林勋章", "梅", "III"), ("M02", "梅林勋章", "梅", "II"),
    ("M03", "梅林勋章", "梅", "I"),
]

# Each palette: rim dark/mid/light/shadow, field top/bottom, ribbon dark/light, glyph.
PALETTES = {
    "学院嘉奖": ("#5b361c", "#c69241", "#ffe3a0", "#986124", "#8e2b2b", "#4a151d", "#a43e35", "#7a272b", "#ffe9ad"),
    "收藏嘉奖": ("#1f2f47", "#8d9bb0", "#e3edf7", "#526378", "#2f527d", "#142443", "#456ca1", "#294374", "#eef3ca"),
    "对角巷嘉奖": ("#493018", "#bd9348", "#f7d88f", "#805b27", "#7b5020", "#39200f", "#a97433", "#72451e", "#ffe9a8"),
    "禁林试炼嘉奖": ("#14352f", "#6e9c7e", "#d7e6b7", "#436657", "#246553", "#0e302a", "#3e826a", "#205445", "#f4e6b4"),
    "每日挑战嘉奖": ("#362243", "#9c7aa1", "#e9d3e9", "#644c72", "#5a3767", "#2d1938", "#7b5287", "#472e5b", "#ffe7b3"),
    "梅林勋章": ("#4b2c17", "#b77839", "#efc27c", "#7d4d20", "#6e341b", "#321b13", "#9d5a28", "#663a1d", "#ffefb6"),
}
MERLIN_RIMS = {
    "bronze": ("#4f2e1a", "#ae672e", "#f0b567", "#7c471f"),
    "silver": ("#343b45", "#aeb9c8", "#f0f5fb", "#727e8e"),
    "gold": ("#573a18", "#d4a431", "#fff0a2", "#9a6d24"),
}
LOCKED_PALETTE = ("#695e54", "#8c7c6a", "#a08e78", "#716557", "#bca68a", "#9d846a", "#7c6e5e", "#95836e", "#49352b")
LOCKED_MERLIN_RIMS = {
    "bronze": ("#70533e", "#967257", "#b59274", "#806049"),
    "silver": ("#63666e", "#8a8d96", "#aeb2bc", "#757880"),
    "gold": ("#786642", "#a08a58", "#c0ab78", "#89754a"),
}

S = 3  # supersampling


def sc(value: float) -> int:
    return int(round(value * S))


def pts(values):
    return [(sc(x), sc(y)) for x, y in values]


def col(value: str, alpha: int = 255):
    value = value.lstrip("#")
    return tuple(int(value[i:i + 2], 16) for i in (0, 2, 4)) + (alpha,)


def alpha_composite(dst: Image.Image, src: Image.Image) -> None:
    dst.alpha_composite(src)


def star(draw: ImageDraw.ImageDraw, cx: float, cy: float, outer: float, inner: float,
         fill, points: int = 5, rotation: float = -90):
    coords = []
    for i in range(points * 2):
        radius = outer if i % 2 == 0 else inner
        angle = math.radians(rotation + i * 180.0 / points)
        coords.append((sc(cx + math.cos(angle) * radius), sc(cy + math.sin(angle) * radius)))
    draw.polygon(coords, fill=fill)


def text_center(draw: ImageDraw.ImageDraw, text: str, cx: float, cy: float, size: float, fill, face=DISPLAY):
    font = ImageFont.truetype(str(face), sc(size))
    box = draw.textbbox((0, 0), text, font=font)
    x = sc(cx) - (box[2] + box[0]) / 2
    y = sc(cy) - (box[3] + box[1]) / 2
    draw.text((x, y), text, font=font, fill=fill)


def make_medallion(badge_id: str, group: str, glyph: str, tier: str, earned: bool) -> Image.Image:
    size = 256
    W = H = size * S
    canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # colours
    if earned:
        p = PALETTES[group]
    else:
        p = LOCKED_PALETTE
    rim_dark, rim_mid, rim_light, rim_shadow, field_top, field_bottom, ribbon_dark, ribbon_light, glyph_col = p
    if tier:
        rim_name = {"III": "bronze", "II": "silver", "I": "gold"}[tier]
        if earned:
            rim_dark, rim_mid, rim_light, rim_shadow = MERLIN_RIMS[rim_name]
        else:
            rim_dark, rim_mid, rim_light, rim_shadow = LOCKED_MERLIN_RIMS[rim_name]

    # soft contact shadow under the medal and ribbons
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.ellipse((sc(35), sc(25), sc(221), sc(213)), fill=(10, 6, 10, 120 if earned else 60))
    sd.polygon(pts([(82, 153), (112, 193), (107, 247), (91, 236), (78, 251), (73, 181)]), fill=(10, 6, 10, 95 if earned else 45))
    sd.polygon(pts([(174, 153), (144, 193), (149, 247), (165, 236), (178, 251), (183, 181)]), fill=(10, 6, 10, 95 if earned else 45))
    shadow = shadow.filter(ImageFilter.GaussianBlur(sc(5)))
    canvas.alpha_composite(shadow)

    draw = ImageDraw.Draw(canvas)

    # The two swallow-tail ribbons behind the medal.
    left_tail = [(86, 142), (127, 158), (122, 244), (104, 232), (86, 251), (83, 173)]
    right_tail = [(170, 142), (129, 158), (134, 244), (152, 232), (170, 251), (173, 173)]
    for tail in (left_tail, right_tail):
        draw.polygon(pts(tail), fill=col(ribbon_dark))
    for tail in ([ (92, 158), (120, 169), (117, 232), (106, 223), (94, 238), (91, 175) ],
                 [ (164, 158), (136, 169), (139, 232), (150, 223), (162, 238), (165, 175) ]):
        draw.polygon(pts(tail), fill=col(ribbon_light))
    # Fold line under the medal.
    draw.line(pts([(99, 182), (111, 203), (118, 214)]), fill=col(rim_light if earned else "#756555", 120), width=sc(2))

    cx, cy = 128.0, 107.0
    # Outer bevel rings.
    draw.ellipse((sc(cx - 91), sc(cy - 91), sc(cx + 91), sc(cy + 91)), fill=col(rim_dark))
    draw.ellipse((sc(cx - 88), sc(cy - 88), sc(cx + 88), sc(cy + 88)), fill=col(rim_mid))
    draw.ellipse((sc(cx - 82), sc(cy - 82), sc(cx + 82), sc(cy + 82)), fill=col(rim_light))
    draw.ellipse((sc(cx - 76), sc(cy - 76), sc(cx + 76), sc(cy + 76)), fill=col(rim_shadow))
    draw.ellipse((sc(cx - 72), sc(cy - 72), sc(cx + 72), sc(cy + 72)), fill=col(rim_mid))
    # Inner field with a soft top-to-bottom gradient.
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).ellipse((sc(cx - 67), sc(cy - 67), sc(cx + 67), sc(cy + 67)), fill=255)
    top = tuple(int(field_top.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4))
    bot = tuple(int(field_bottom.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4))
    grad = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gp = grad.load()
    y0, y1 = sc(cy - 67), sc(cy + 67)
    for y in range(max(0, y0), min(H, y1 + 1)):
        t = max(0.0, min(1.0, (y - y0) / max(1, y1 - y0)))
        cc = tuple(int(top[i] * (1 - t) + bot[i] * t) for i in range(3)) + (255,)
        for x in range(sc(cx - 68), sc(cx + 68)):
            gp[x, y] = cc
    grad.putalpha(mask)
    alpha_composite(canvas, grad)
    draw = ImageDraw.Draw(canvas)

    # Decorative rim beads and an inner line.
    bead_count = 28
    for i in range(bead_count):
        angle = math.tau * i / bead_count
        bx = cx + math.cos(angle) * 78.0
        by = cy + math.sin(angle) * 78.0
        r = 1.5 if earned else 1.2
        draw.ellipse((sc(bx - r), sc(by - r), sc(bx + r), sc(by + r)),
                     fill=col(rim_light, 230 if earned else 135))
    draw.ellipse((sc(cx - 58), sc(cy - 58), sc(cx + 58), sc(cy + 58)),
                 outline=col(rim_light if earned else rim_mid, 190 if earned else 115), width=sc(1.8))
    # A short glossy highlight arc at upper left.
    if earned:
        draw.arc((sc(cx - 84), sc(cy - 84), sc(cx + 84), sc(cy + 84)), 198, 266, fill=col(rim_light, 200), width=sc(2.4))
        draw.arc((sc(cx - 60), sc(cy - 60), sc(cx + 60), sc(cy + 60)), 206, 250, fill=col(field_top, 0), width=1)

    # Emblem glyph / Merlin tier plaque.
    if tier:
        # laurel-like light beads hugging the sides of the inner field
        for side in (-1, 1):
            for i in range(6):
                a = math.radians(118 + i * 20)
                lx = cx + side * math.cos(a) * 53
                ly = cy + 62 + math.sin(a) * 20
                draw.ellipse((sc(lx - 2.6), sc(ly - 4.0), sc(lx + 2.6), sc(ly + 4.0)),
                             fill=col(rim_light, 175 if earned else 95))
        text_center(draw, glyph, cx, cy - 13, 58, col(glyph_col, 255 if earned else 225), DISPLAY)
        draw.rounded_rectangle((sc(cx - 29), sc(cy + 31), sc(cx + 29), sc(cy + 57)),
                               radius=sc(9), fill=col(rim_dark), outline=col(rim_light, 210), width=sc(1.6))
        text_center(draw, tier, cx, cy + 43, 15, col(rim_light), DISPLAY)
    else:
        # shadowed embossed character
        text_center(draw, glyph, cx + 1.4, cy + 2.0, 65, col("#160e12", 125 if earned else 60), DISPLAY)
        text_center(draw, glyph, cx, cy, 65, col(glyph_col, 255 if earned else 232), DISPLAY)
        if earned:
            draw.line(pts([(cx - 25, cy + 35), (cx + 24, cy + 35)]), fill=col(rim_light, 110), width=sc(1.2))

    if earned:
        # tiny sparkles make the gilding read at tile size
        for sx, sy, r in [(199, 45, 6.0), (59, 54, 4.2), (208, 165, 3.4)]:
            draw.polygon(pts([(sx, sy - r), (sx + r * .25, sy - r * .25), (sx + r, sy),
                              (sx + r * .25, sy + r * .25), (sx, sy + r), (sx - r * .25, sy + r * .25),
                              (sx - r, sy), (sx - r * .25, sy - r * .25)]), fill=col("#fff4c4", 235))

    return canvas.resize((size, size), Image.Resampling.LANCZOS)


def make_entry_icon() -> Image.Image:
    W = H = 256 * S
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    # outer shadow
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle((sc(24), sc(19), sc(232), sc(242)), radius=sc(26), fill=(8, 5, 9, 150))
    img.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(sc(6))))
    d = ImageDraw.Draw(img)

    # wooden cabinet with an arched top crest
    d.rounded_rectangle((sc(27), sc(21), sc(229), sc(239)), radius=sc(25), fill=col("#3a241d"))
    d.rounded_rectangle((sc(32), sc(27), sc(224), sc(233)), radius=sc(21), outline=col("#8b552f"), width=sc(3))
    d.rounded_rectangle((sc(36), sc(31), sc(220), sc(229)), radius=sc(18), outline=col("#e1b768"), width=sc(2))
    # top pediment and finial
    d.pieslice((sc(83), sc(8), sc(173), sc(75)), 180, 360, fill=col("#4a2e21"), outline=col("#d5a154"), width=sc(3))
    d.ellipse((sc(120), sc(8), sc(136), sc(24)), fill=col("#e6bd6e"), outline=col("#8e5b2e"), width=sc(1.4))
    star(d, 128, 36, 10, 4.2, col("#ffe7a0"))

    # dark velvet interior
    d.rounded_rectangle((sc(48), sc(52), sc(208), sc(208)), radius=sc(14), fill=col("#231727"), outline=col("#d1a55a"), width=sc(2))
    d.rounded_rectangle((sc(53), sc(57), sc(203), sc(203)), radius=sc(11), outline=col("#8f653a", 180), width=sc(1))
    # a soft warm spotlight behind the cup
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse((sc(68), sc(57), sc(188), sc(160)), fill=(244, 177, 78, 72))
    img.alpha_composite(glow.filter(ImageFilter.GaussianBlur(sc(13))))
    d = ImageDraw.Draw(img)

    # shelf with brass edge and brackets
    d.rounded_rectangle((sc(48), sc(151), sc(208), sc(161)), radius=sc(4), fill=col("#b88640"))
    d.rectangle((sc(51), sc(151), sc(205), sc(154)), fill=col("#f1cd7f"))
    d.line((sc(64), sc(161), sc(64), sc(172)), fill=col("#d2a355"), width=sc(3))
    d.line((sc(192), sc(161), sc(192), sc(172)), fill=col("#d2a355"), width=sc(3))

    # trophy cup on top shelf
    gold, light, dark = "#e6b858", "#ffe7a0", "#9f6b2d"
    # handles
    d.arc((sc(86), sc(77), sc(121), sc(123)), 90, 270, fill=col(gold), width=sc(5))
    d.arc((sc(135), sc(77), sc(170), sc(123)), 270, 450, fill=col(gold), width=sc(5))
    # bowl, rim and stem
    d.polygon(pts([(102, 72), (154, 72), (148, 105), (137, 121), (119, 121), (108, 105)]), fill=col(gold))
    d.polygon(pts([(110, 77), (121, 77), (124, 110), (119, 117), (112, 104)]), fill=col(light, 190))
    d.ellipse((sc(97), sc(66), sc(159), sc(85)), fill=col(light), outline=col(dark), width=sc(1.5))
    d.ellipse((sc(105), sc(70), sc(151), sc(80)), fill=col("#b17b35"))
    d.rounded_rectangle((sc(121), sc(118), sc(135), sc(145)), radius=sc(3), fill=col(gold))
    d.rounded_rectangle((sc(110), sc(142), sc(146), sc(150)), radius=sc(3), fill=col(dark))
    d.rounded_rectangle((sc(103), sc(150), sc(153), sc(158)), radius=sc(3), fill=col(gold))
    star(d, 128, 98, 11, 4.6, col("#fff2bd"))

    # bottom shelf: rolled parchment certificate with a red wax seal
    d.rounded_rectangle((sc(70), sc(176), sc(168), sc(204)), radius=sc(4), fill=col("#efd9a5"), outline=col("#9a713d"), width=sc(1.5))
    d.rounded_rectangle((sc(63), sc(172), sc(76), sc(207)), radius=sc(6), fill=col("#d4b77e"), outline=col("#9a713d"), width=sc(1.3))
    d.rounded_rectangle((sc(162), sc(172), sc(175), sc(207)), radius=sc(6), fill=col("#d4b77e"), outline=col("#9a713d"), width=sc(1.3))
    for yy, xx in [(182, 150), (187, 143), (192, 132), (197, 138)]:
        d.line((sc(84), sc(yy), sc(xx), sc(yy)), fill=col("#8e6238", 190), width=sc(1.5))
    # wax seal and ribbon
    d.polygon(pts([(143, 197), (153, 207), (157, 197), (167, 206), (163, 188)]), fill=col("#8b2423"))
    d.ellipse((sc(144), sc(186), sc(168), sc(210)), fill=col("#a7322c"), outline=col("#e2ad55"), width=sc(1.5))
    star(d, 156, 198, 6.0, 2.5, col("#ffdca0"))

    # gold glass glints
    d.line(pts([(59, 68), (59, 112)]), fill=col("#ffedc0", 125), width=sc(2))
    d.line(pts([(66, 63), (93, 63)]), fill=col("#ffedc0", 95), width=sc(2))
    # extra twinkles outside the cabinet
    for sx, sy, r in [(221, 49, 7), (242, 116, 4.5), (18, 80, 5.2), (207, 222, 4)]:
        d.polygon(pts([(sx, sy - r), (sx + r * .25, sy - r * .25), (sx + r, sy),
                       (sx + r * .25, sy + r * .25), (sx, sy + r), (sx - r * .25, sy + r * .25),
                       (sx - r, sy), (sx - r * .25, sy - r * .25)]), fill=col("#ffeab0", 230))

    return img.resize((256, 256), Image.Resampling.LANCZOS)


def menu_medal() -> Image.Image:
    # Same brass rim and ink colour as the four original circular shortcuts.
    icon = Image.open(UI / "cup.webp").convert("RGBA").resize((464, 464), Image.Resampling.LANCZOS)
    d = ImageDraw.Draw(icon)
    line = "#ffedbc"
    d.ellipse((132, 132, 332, 332), fill="#3e2525")
    d.line([(186, 239), (163, 310), (200, 292), (219, 322), (231, 261)], fill=line, width=9, joint="curve")
    d.line([(278, 239), (301, 310), (264, 292), (245, 322), (233, 261)], fill=line, width=9, joint="curve")
    d.ellipse((172, 148, 292, 268), fill="#3e2525", outline=line, width=10)
    d.polygon([(232+math.sin(i*math.pi/5)*(38 if i%2==0 else 17),
                209-math.cos(i*math.pi/5)*(38 if i%2==0 else 17)) for i in range(10)], fill=line)
    return icon.resize((116, 116), Image.Resampling.LANCZOS)


def save_asset(img: Image.Image, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path, "WEBP", quality=95, method=6, lossless=False)
    print("wrote", path.relative_to(ROOT), img.size)


def main() -> None:
    save_asset(menu_medal(), UI / "honor_medal.webp")
    save_asset(make_entry_icon(), UI / "honor_entry.webp")
    for badge_id, group, glyph, tier in BADGES:
        save_asset(make_medallion(badge_id, group, glyph, tier, True), UI / f"honor_badge_{badge_id}.webp")
        save_asset(make_medallion(badge_id, group, glyph, tier, False), UI / f"honor_badge_{badge_id}_locked.webp")


if __name__ == "__main__":
    main()
