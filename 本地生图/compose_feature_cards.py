"""Compose the C13/C14 cards and refresh P07/M04 wording from existing frames.

Usage (from the workspace root):

    python -X utf8 本地生图/compose_feature_cards.py \
        --project <godot project directory> \
        --illustration-dir <directory with 无字插画>

The project's original 1200x1800 frames and parchment strips are reused; the
older release image sets are never overwritten.
"""
import argparse
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

import creature_cards as cc


ROOT = Path(__file__).resolve().parent
MAIN_SET = ROOT.parent / "output" / "imagegen" / "02-全套卡牌" / "卡牌"
FRAMES = ROOT / "卡框"
LANCZOS = Image.Resampling.LANCZOS


def ribbon(draw_image: Image.Image, title: str, rare: bool = False, corner_tag: str = "衍生物") -> None:
    """The creature ribbon and top-right 衍生物 tag, with a custom title."""
    image = draw_image
    tile = image.crop((272, 1152, 912, 1301))
    green = cc.ImageOps.colorize(tile.convert("L"), "#051b21", "#fff5b1", "#1f6954", midpoint=105)
    mask = Image.new("L", tile.size)
    m = ImageDraw.Draw(mask)
    tail = [(2, 133), (37, 98), (10, 67), (119, 75), (178, 127), (119, 141), (38, 144)]
    for sign in (1, -1):
        m.polygon([(x if sign > 0 else 641 - x, y) for x, y in tail], fill=255)
    image.paste(green, (272, 1152), mask)
    d = ImageDraw.Draw(image)
    for inset, fill in [(0, "#391e15"), (5, "#a8773c"), (8, cc.GOLD), (12, cc.PINE)]:
        curve = [(593 + side * (232 - inset), 1187 + inset) for side in [-1, 1]]
        top = [(x, round(1154 + inset + 19 * ((x - 593) / (232 - inset)) ** 2))
               for x in range(curve[0][0] + 19, curve[1][0] - 18)]
        bottom = [(x, round(1271 - inset + 14 * ((x - 593) / (232 - inset)) ** 2))
                  for x in range(curve[1][0] - 35, curve[0][0] + 34, -1)]
        d.polygon([curve[0], *top, curve[1], (curve[1][0] - 15, 1271 - inset),
                   *bottom, (curve[0][0] + 15, 1271 - inset)], fill=fill)
    for x in (427, 759):
        cc.paw(d, x, 1220, .83, cc.GOLD)
    cc.label(d, 593, 1217, title, 48 if len(title) > 4 else 52, cc.CREAM, shadow=True)
    if corner_tag:
        # Upper-right corner tag stays readable on both dark and light illustrations.
        for inset, color in [(0, "#312019"), (4, cc.GOLD), (7, "#996932"), (10, "#472236" if rare else cc.PINE)]:
            d.rounded_rectangle((875 + inset, 86 + inset, 1107 - inset, 176 - inset), radius=28 - inset, fill=color)
        cc.paw(d, 918, 132, .86, cc.GOLD)
        cc.label(d, 1022, 130, corner_tag, 42 if len(corner_tag) > 3 else 44, cc.CREAM, shadow=True)
    for x, sign in [(85, 1), (1101, -1)]:
        cc.feather(d, x, 1633, sign)


def zero_coin() -> Image.Image:
    """Rebuild the cost-1 coin's center as a clean 0 while keeping its gold rim."""
    coin = Image.open(FRAMES / "I08.png").convert("RGBA").crop((0, 0, 306, 309))
    pixels = np.array(coin)
    arr = pixels[:, :, :3].astype(np.float32)
    h, w = arr.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    cx, cy = 153.0, 153.0
    radius = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
    lum = arr @ np.array([.299, .587, .114], dtype=np.float32)
    opposite = arr[::-1, ::-1, :].copy()
    opposite_lum = lum[::-1, ::-1]
    digit = (radius < 64) & (lum < 118) & (opposite_lum > 122)
    arr[digit] = opposite[digit]
    fixed = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    fixed.putalpha(coin.getchannel("A"))
    d = ImageDraw.Draw(fixed)
    cc.label(d, 154, 151, "0", 112, "#4c2b15", cc.TITLE, shadow=True)
    return fixed


def custom_effect_lines(image: Image.Image, lines: list[str], size: int, gap: int, cy: float = 1550) -> None:
    d = ImageDraw.Draw(image)
    face = cc.font(size, cc.BODY)
    while max(d.textlength(line, font=face) for line in lines) > 898:
        size -= 1
        face = cc.font(size, cc.BODY)
    for i, line in enumerate(lines):
        cc.label(d, 593, cy + (i - (len(lines) - 1) / 2) * gap, line, size, cc.INK, cc.BODY)


def main_frame_for_c13() -> Image.Image:
    frame = Image.open(FRAMES / "P08.png").convert("RGBA")
    coin = Image.open(FRAMES / "P05.png").convert("RGBA").crop((0, 0, 306, 309))
    frame.paste(coin, (0, 0))
    cc.erase_ink(frame, (350, 1290, 837, 1416))
    cc.erase_ink(frame, (165, 1451, 1022, 1655))
    cc.erase_ink(frame, (536, 1654, 650, 1721))
    ribbon(frame, "神奇动物", False, "可收藏")
    d = ImageDraw.Draw(frame)
    cc.label(d, 593, 1356, "狼人", 92)
    cc.stat(d, 187, "攻", 3, "#74311d")
    cc.stat(d, 999, "血", 3, cc.PINE)
    custom_effect_lines(frame, ["满月环境下攻击 +2；", "非满月无额外效果。"], 48, 64)
    cc.label(d, 593, 1687, "C13", 36, "#77482a")
    return frame


def token_frame_for_c14() -> Image.Image:
    frame = Image.open(FRAMES / "P08.png").convert("RGBA")
    frame.paste(zero_coin(), (0, 0))
    cc.erase_ink(frame, (350, 1290, 837, 1416))
    cc.erase_ink(frame, (165, 1451, 1022, 1655))
    cc.erase_ink(frame, (536, 1654, 650, 1721))
    ribbon(frame, "变形衍生物", False, "衍生物")
    d = ImageDraw.Draw(frame)
    cc.label(d, 593, 1356, "猫", 92)
    cc.stat(d, 187, "攻", 0, "#74311d")
    cc.stat(d, 999, "血", 1, cc.PINE)
    custom_effect_lines(frame, ["不能攻击，无特殊效果。"], 49, 64)
    cc.label(d, 593, 1687, "C14", 36, "#77482a")
    return frame


def compose_with_frame(raw_path: Path, frame: Image.Image) -> Image.Image:
    art = Image.open(raw_path).convert("RGBA").resize((1125, 1220), LANCZOS)
    result = Image.new("RGBA", (1200, 1800))
    result.paste(art, (32, 35))
    result.alpha_composite(frame)
    return result


def save_webp(image: Image.Image, path: Path) -> None:
    out = image.copy()
    out.thumbnail((600, 900), LANCZOS)
    path.parent.mkdir(parents=True, exist_ok=True)
    out.save(path, quality=93, method=6)


def save_face(raw_path: Path, key: str, path: Path) -> None:
    cc.CROPS.update({"C13": (.50, .43, .60), "C14": (.50, .43, .62)})
    face = cc.portrait(raw_path, key)
    path.parent.mkdir(parents=True, exist_ok=True)
    face.save(path, quality=93, method=6)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--project", type=Path, required=True)
    parser.add_argument("--illustration-dir", type=Path, required=True)
    args = parser.parse_args()
    raw_dir = args.illustration_dir / "无字插画"
    project = args.project / "assets"
    cards_out = project / "cards"
    ui_out = project / "ui"
    raw_c13 = raw_dir / "C13-狼人.png"
    raw_c14 = raw_dir / "C14-猫.png"

    c13 = compose_with_frame(raw_c13, main_frame_for_c13())
    c14 = compose_with_frame(raw_c14, token_frame_for_c14())
    save_webp(c13, cards_out / "C13.webp")
    save_webp(c14, cards_out / "C14.webp")
    save_face(raw_c13, "C13", ui_out / "face_C13.webp")
    save_face(raw_c14, "C14", ui_out / "face_C14.webp")

    # Refresh wording on the two existing cards without touching their art.
    p07 = Image.open(MAIN_SET / "P07-米勒娃·麦格.png").convert("RGBA")
    cc.erase_ink(p07, (165, 1451, 1022, 1655))
    custom_effect_lines(p07, [
        "出场时，将同列敌方前排最左单位变形为“猫”。",
        "猫的生命为原单位剩余生命（最多4），",
        "攻击0且不能攻击。原单位与装备进弃牌堆，",
        "不触发死亡效果，变形永久生效。"
    ], 36, 48)
    save_webp(p07, cards_out / "P07.webp")

    m04 = Image.open(MAIN_SET / "M04-狼毒药剂.png").convert("RGBA")
    cc.erase_ink(m04, (165, 1451, 1022, 1655))
    custom_effect_lines(m04, [
        "同列敌方单位本回合攻击力减半（向下取整）。",
        "野兽或狼人改为本回合不能攻击；对巫师无效。",
        "持续到本回合结束。"
    ], 38, 56)
    save_webp(m04, cards_out / "M04.webp")

    # Archive the composed 1200x1800 feature art beside its source illustrations.
    args.illustration_dir.mkdir(parents=True, exist_ok=True)
    c13.save(args.illustration_dir / "C13-狼人-卡面.png", compress_level=5)
    c14.save(args.illustration_dir / "C14-猫-卡面.png", compress_level=5)
    p07.save(args.illustration_dir / "P07-米勒娃·麦格-卡面.png", compress_level=5)
    m04.save(args.illustration_dir / "M04-狼毒药剂-卡面.png", compress_level=5)
    print("已写入：", cards_out, ui_out)


if __name__ == "__main__":
    main()
