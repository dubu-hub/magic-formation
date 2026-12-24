"""Compose the four revised new-card illustrations into the project's existing 1200x1800 frames.

Run from the workspace root with a Pillow-capable Python:

    python -X utf8 本地生图/compose_final_new_cards.py

The illustrations live in output/imagegen/07-新卡终稿-构图修订/无字插画/.
The composed PNGs are written beside them under 卡牌/; this script does not
touch the Godot project. Use --project to also refresh the runtime card art.
"""
import argparse
import json
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT))
import creature_cards as cc
import compose_feature_cards as fc

DEST = ROOT.parent / 'output/imagegen/07-新卡终稿-构图修订'
RAW = DEST / '无字插画'
CARDS = DEST / '卡牌'
FRAMES = ROOT / '卡框'
LANCZOS = Image.Resampling.LANCZOS


def compose_with_frame(raw_path: Path, frame: Image.Image) -> Image.Image:
    art = Image.open(raw_path).convert('RGBA').resize((1125, 1220), LANCZOS)
    result = Image.new('RGBA', (1200, 1800))
    result.paste(art, (32, 35))
    result.alpha_composite(frame)
    return result


def frame_p13():
    frame = Image.open(FRAMES / 'P11.png').convert('RGBA')
    cc.erase_ink(frame, (180, 1280, 1010, 1430))
    cc.erase_ink(frame, (165, 1451, 1022, 1655))
    cc.erase_ink(frame, (536, 1654, 650, 1721))
    d = ImageDraw.Draw(frame)
    title_font = ImageFont.truetype(str(cc.FONTS / 'NotoSerifSC-VF.ttf'), 80)
    title_font.set_variation_by_name('Black')
    left, top, right, bottom = d.textbbox((0, 0), '纽特·斯卡曼德', font=title_font)
    d.text((round(593 - (left + right) / 2), round(1352 - (top + bottom) / 2)),
           '纽特·斯卡曼德', cc.INK, font=title_font)
    cc.effect_text(frame, ['出场时召唤两只 2 费神奇动物', '临时衍生物到相邻列前排空格；', '前排已满则到后排。'])
    d = ImageDraw.Draw(frame)
    cc.label(d, 593, 1687, 'P13', 36, '#77482a')
    return frame


def frame_i13():
    frame = Image.open(FRAMES / 'I12.png').convert('RGBA')
    cc.erase_ink(frame, (220, 1280, 970, 1430))
    cc.erase_ink(frame, (165, 1451, 1022, 1655))
    cc.erase_ink(frame, (536, 1654, 650, 1721))
    d = ImageDraw.Draw(frame)
    cc.label(d, 593, 1352, '神奇动物皮箱', 86)
    cc.effect_text(frame, ['场地（全局）：每回合开始时随机将一张',
                           '1 费神奇动物临时衍生物加入手牌；',
                           '手牌已满则进入弃牌堆（每回合限 1 次）。'])
    d = ImageDraw.Draw(frame)
    cc.label(d, 593, 1687, 'I13', 36, '#77482a')
    return frame


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--project', type=Path, help='可选：同时更新指定 Godot 工程的 P13/I13/C13/C14 卡面与头像')
    args = parser.parse_args()
    CARDS.mkdir(parents=True, exist_ok=True)
    raws = {
        'P13': RAW / 'P13-纽特·斯卡曼德.png',
        'I13': RAW / 'I13-神奇动物皮箱.png',
        'C13': RAW / 'C13-狼人.png',
        'C14': RAW / 'C14-猫.png',
    }
    results = {
        'P13': compose_with_frame(raws['P13'], frame_p13()),
        'I13': compose_with_frame(raws['I13'], frame_i13()),
        'C13': compose_with_frame(raws['C13'], fc.main_frame_for_c13()),
        'C14': compose_with_frame(raws['C14'], fc.token_frame_for_c14()),
    }
    names = {'P13': 'P13-纽特·斯卡曼德.png', 'I13': 'I13-神奇动物皮箱.png',
             'C13': 'C13-狼人.png', 'C14': 'C14-猫.png'}
    for key, result in results.items():
        result.save(CARDS / names[key], compress_level=5)
        print('已合成：', CARDS / names[key])

    if args.project:
        project = args.project / 'assets'
        crops = {'C13': (.50, .43, .60), 'C14': (.50, .43, .62)}
        cc.CROPS.update(crops)
        # Runtime card art: 600x900 webp, as with the other cards.
        for key, result in results.items():
            thumb = result.copy(); thumb.thumbnail((600, 900), LANCZOS)
            (project / 'cards').mkdir(parents=True, exist_ok=True)
            thumb.save(project / 'cards' / f'{key}.webp', 'WEBP', quality=93, method=6)
        # Faces are only used for the two creature / token entries; P13/I13 use full cards in the folio.
        for key in ('C13', 'C14'):
            (project / 'ui').mkdir(parents=True, exist_ok=True)
            face = cc.portrait(raws[key], key)
            face.save(project / 'ui' / f'face_{key}.webp', quality=93, method=6)
        print('已更新运行工程：', args.project)


if __name__ == '__main__':
    main()
