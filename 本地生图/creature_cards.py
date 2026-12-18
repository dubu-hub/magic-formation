"""Compose the local creature illustrations using the project's gold frames."""
import csv
import json
from functools import lru_cache
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageOps

import render

ROOT = Path(__file__).resolve().parent
DEFAULT_SET = render.OUTPUT / '04-神奇动物衍生池'
MAIN_SET = render.OUTPUT / '02-全套卡牌' / '卡牌'
CARDS = json.loads((ROOT / '神奇动物卡表.json').read_text(encoding='utf-8-sig'))
BY_ID = {c['id']: c for c in CARDS}
MAIN_LINES = {
    'P05': ['出场时，随机将一张 1 费', '神奇动物衍生物加入手牌。'],
    'P08': ['同列友方神奇动物获得 +2 HP。'],
    'S12': ['在我方一列召唤 4 点生命的守护神，', '持续 2 回合。守护神在场时，', '你的巫师免疫直接攻击。'],
}
FONTS = Path('C:/Windows/Fonts')
TITLE = 'Source Han Serif SC Heavy (TrueType).ttf'
BODY = 'Noto Sans SC Medium (TrueType).otf'
GOLD = '#ffdf97'
CREAM = '#fff4c8'
INK = '#3f281b'
PINE = '#123d35'
LANCZOS = Image.Resampling.LANCZOS


@lru_cache(maxsize=32)
def font(size, family=TITLE):
    return ImageFont.truetype(str(FONTS / family), size)


def label(draw, x, y, text, size, color=INK, family=TITLE, shadow=False):
    face = font(size, family)
    left, top, right, bottom = draw.textbbox((0, 0), text, font=face)
    pos = (round(x-(left+right)/2), round(y-(top+bottom)/2))
    if shadow:
        draw.text((pos[0]+1, pos[1]+3), text, '#29170e', face)
    draw.text(pos, text, color, face)


@lru_cache(maxsize=1)
def paper():
    # Mirror a clean strip of the same parchment, preserving its shading across x.
    strip = Image.open(ROOT/'卡框/P08.png').convert('RGBA').crop((0, 1461, 1200, 1509))
    tile = Image.new('RGBA', (1200, 288))
    for i in range(6):
        tile.paste(strip if i % 2 == 0 else ImageOps.flip(strip), (0, i*48))
    return tile


def erase_ink(image, box):
    x, y, right, bottom = box
    w, h = right-x, bottom-y
    patch = paper().crop((x, 0, right, h))
    mask = Image.new('L', (w,h))
    ImageDraw.Draw(mask).rectangle((8,8,w-8,h-8), fill=255)
    image.paste(patch, (x,y), mask.filter(ImageFilter.GaussianBlur(4)))


def paw(draw, x, y, scale, color):
    for dx, dy, rx, ry in [(-18,-6,5,8),(-7,-16,6,9),(7,-16,6,9),(18,-6,5,8),
                           (0,6,11,10),(-7,12,9,8),(7,12,9,8)]:
        draw.ellipse((x+(dx-rx)*scale, y+(dy-ry)*scale, x+(dx+rx)*scale, y+(dy+ry)*scale), fill=color)


def feather(draw, x, y, direction):
    outline = [(0,0),(8,-21),(30,-46),(26,-33),(39,-51),(73,-65),(105,-67),
               (90,-45),(73,-31),(52,-25),(66,-23),(49,-15),(23,-13),(8,-6)]
    draw.polygon([(x+direction*a,y+b) for a,b in outline], fill='#915f2c')
    draw.line([(x+direction*a,y+b) for a,b in [(-8,5),(23,-19),(55,-38),(86,-54)]], fill='#fae4ab', width=3)


def ribbon(image, rare):
    # Trace the old silk ribbon's two tails and re-use its light / shadow texture.
    tile = image.crop((272,1152,912,1301))
    green = ImageOps.colorize(tile.convert('L'), '#051b21', '#fff5b1', '#1f6954', midpoint=105)
    mask = Image.new('L',tile.size)
    m = ImageDraw.Draw(mask)
    tail = [(2,133),(37,98),(10,67),(119,75),(178,127),(119,141),(38,144)]
    for sign in (1,-1):
        m.polygon([(x if sign>0 else 641-x,y) for x,y in tail], fill=255)
    image.paste(green, (272,1152), mask)
    draw = ImageDraw.Draw(image)
    for inset, fill in [(0,'#391e15'),(5,'#a8773c'),(8,GOLD),(12,PINE)]:
        curve = [(593+side*(232-inset),1187+inset) for side in [-1,1]]
        top = [(x, round(1154+inset + 19*((x-593)/(232-inset))**2)) for x in range(curve[0][0]+19,curve[1][0]-18)]
        bottom = [(x, round(1271-inset + 14*((x-593)/(232-inset))**2)) for x in range(curve[1][0]-35,curve[0][0]+34,-1)]
        draw.polygon([curve[0],*top,curve[1],(curve[1][0]-15,1271-inset),*bottom,(curve[0][0]+15,1271-inset)], fill=fill)
    for x in (427,759):
        paw(draw,x,1220,.83,GOLD)
    label(draw,593,1217,'神奇动物',52,CREAM,shadow=True)
    # Upper corner tag remains readable on a light illustration or against the night sky.
    for inset,color in [(0,'#312019'),(4,GOLD),(7,'#996932'),(10,'#472236' if rare else PINE)]:
        draw.rounded_rectangle((875+inset,86+inset,1107-inset,176-inset),radius=28-inset,fill=color)
    paw(draw,918,132,.86,GOLD)
    label(draw,1020,130,'衍生物',44,CREAM,shadow=True)
    for x,sign in [(85,1),(1101,-1)]:
        feather(draw,x,1633,sign)


def stat(draw, x, title, value, fill):
    for pad, color in [(0,'#55331b'),(3,'#d6ae64'),(6,'#fae2a9'),(9,fill)]:
        draw.rounded_rectangle((x-86+pad,1313+pad,x+86-pad,1406-pad),radius=44-pad,fill=color)
    label(draw,x-30,1360,title,36,CREAM,shadow=True)
    label(draw,x+30,1357,str(value),60,CREAM,shadow=True)


def effect_text(image, lines):
    d = ImageDraw.Draw(image)
    size = 49 if len(lines)<3 else 45
    while max(d.textlength(line,font(size,BODY)) for line in lines)>898:
        size -= 1
    for i,line in enumerate(lines):
        label(d,593,1550+(i-(len(lines)-1)/2)*65,line,size,INK,BODY)


def creature_frame(card):
    key = card['id']
    frame = Image.open(ROOT/'卡框/P08.png').convert('RGBA')
    cost_key = {1:'I08',2:'P02',3:'P05',4:'P08'}[card['cost']]
    coin = Image.open(ROOT/'卡框'/f'{cost_key}.png').convert('RGBA')
    frame.paste(coin.crop((0,0,306,309)), (0,0))
    erase_ink(frame, (350,1290,837,1416))
    erase_ink(frame, (205,1498,981,1605))
    erase_ink(frame, (536,1654,650,1721))
    ribbon(frame,card['rarity']=='rare')
    d = ImageDraw.Draw(frame)
    label(d,593,1356,card['name'],min(92, 568//len(card['name'])))
    stat(d,187,'攻',card['attack'],'#74311d')
    stat(d,999,'血',card['health'],PINE)
    label(d,593,1687,key,36,'#77482a')
    text = card['effect']
    if key=='C12':
        text = text.replace('空格；','空格；\n').replace('不复活。','不复活。\n')
    elif '，' in text:
        text = text.replace('，','，\n',1)
    elif text.startswith('嘲讽'):
        text = text.replace('普通攻击','普通攻击\n')
    effect_text(frame,text.splitlines())
    return frame


def revise_main(image, key):
    erase_ink(image,(165,1451,1022,1655))
    effect_text(image, MAIN_LINES[key])
    return image


def filename(card):
    return f"{card['id']}-{card['name']}.png"


def write_index(dest, keys):
    with (dest/'卡牌索引.csv').open('w', newline='', encoding='utf-8-sig') as file:
        rows = csv.writer(file)
        rows.writerow(['ID', '名称', '费用', 'HP', 'ATK', '效果', '来源/备注', 'artPrompt', '成图文件名'])
        for key in keys:
            card = BY_ID[key]
            rows.writerow([key, card['name'], card['cost'], card['health'], card['attack'],
                           card['effect'], card['source'], card['artPrompt'], filename(card)])


def compose_set(dest, keys):
    cards_dir = dest/'卡牌'
    cards_dir.mkdir(parents=True,exist_ok=True)
    previews=[]
    for key in keys:
        card = BY_ID[key]
        name = filename(card)
        art = Image.open(dest/'无字插画'/name).convert('RGBA')
        result = Image.new('RGBA',(1200,1800))
        result.paste(art.resize((1125,1220),LANCZOS),(32,35))
        result.alpha_composite(creature_frame(card))
        result.save(cards_dir/name,compress_level=5)
        result.thumbnail((640,960),LANCZOS)
        previews.append(result)
    render.proofsheet(previews,dest/'神奇动物总览.jpg')
    write_index(dest, keys)


def compose_main(dest):
    folder = dest/'关联主卡'
    folder.mkdir(exist_ok=True)
    for key in MAIN_LINES:
        original = next(MAIN_SET.glob(f'{key}-*.png'))
        image = Image.open(original).convert('RGBA')
        revise_main(image, key).save(folder/original.name,compress_level=5)


# (centre x, centre y, field width), relative to the unframed art.
CROPS = {
    'C01': (.46,.35,.60), 'C02': (.49,.44,.48), 'C03': (.41,.35,.65),
    'C04': (.39,.41,.52), 'C05': (.56,.33,.53), 'C06': (.35,.29,.48),
    'C07': (.56,.42,.52), 'C08': (.46,.57,.50), 'C09': (.49,.28,.45),
    'C10': (.27,.46,.50), 'C11': (.51,.43,.96), 'C12': (.49,.44,.66),
}


def portrait(path, key):
    im = Image.open(path).convert('RGB')
    x,y,scale = CROPS[key]
    size = int(im.width*scale)
    left = max(0,min(im.width-size, round(im.width*x-size/2)))
    top = max(0,min(im.height-size, round(im.height*y-size/2)))
    face = im.crop((left,top,left+size,top+size)).resize((192,192),LANCZOS)
    mask = Image.new('L',(768,768))
    ImageDraw.Draw(mask).ellipse((0,0,767,767),fill=255)
    face.putalpha(mask.resize(face.size,LANCZOS))
    return face


def export_creatures(project, dest=DEFAULT_SET):
    for card in CARDS:
        name = filename(card)
        key = card['id']
        image = Image.open(dest/'卡牌'/name).convert('RGBA')
        image.thumbnail((600,900),LANCZOS)
        image.save(project/'assets/cards'/f'{key}.webp',quality=93,method=6)
        face = portrait(dest/'无字插画'/name, key)
        face.save(project/'assets/ui'/f'face_{key}.webp',quality=93,method=6)


if __name__ == '__main__':
    compose_set(DEFAULT_SET, list(BY_ID))
    compose_main(DEFAULT_SET)
    print('已重新合成神奇动物及关联主卡，保留无字原画。', DEFAULT_SET)
