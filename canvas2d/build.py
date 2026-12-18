"""Rebuild the standalone Appendix D duel from the local artwork, with no server."""
from pathlib import Path
from base64 import b64encode
from io import BytesIO
from zipfile import ZipFile, ZIP_DEFLATED
import json, re
from PIL import Image, ImageOps, ImageDraw
from fontTools import subset
from fontTools.ttLib import TTFont

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
ASSETS = ROOT / 'godot/assets'
OUT = ROOT / 'output/魔法布阵-Canvas2D'
ZIP = OUT.with_suffix('.zip')
IDS = [f'S{i:02}' for i in range(1, 16)] + ['I08','M05','M07','M09','M12','P01','P02','P04','P06','P10','P11']
DATA = {c['id']: c for c in json.loads((ROOT/'godot/data/cards.json').read_text('utf8'))}
for i, (name, cost, effect) in enumerate([
    ('夺魂咒', 3, '令目标本回合攻击同列友军。'),
    ('钻心咒', 4, '造成 2 点伤害，目标本回合无法攻击。'),
    ('阿瓦达索命', 5, '击倒一名敌方伙伴，本回合不能再出牌。')], 13):
    key = f'S{i:02}'
    DATA[key] = dict(id=key, name=name, cost=cost, type='spell', target='enemy_column', effect=effect+'己方巫师反噬 1 点。')


def encode(value):
    return b64encode(value).decode('ascii')


def webp(im, width, q):
    buf = BytesIO()
    im = im.resize((width, round(im.height*width/im.width)), Image.Resampling.LANCZOS)
    im.save(buf,'WEBP',quality=q,method=5)
    return 'data:image/webp;base64,' + encode(buf.getvalue())


def asset(name):
    return Image.open(ASSETS/f'{name}.webp').convert('RGBA')


def card(key):
    # Reuse the project's artwork and gilding. Render names, costs and effects at display DPI.
    if key in ('S13','S14','S15'):
        src, tint, frame = {'S13':('M11','#8C47BA','S02'), 'S14':('I06','#B42125','S03'), 'S15':('S01','#56C53B','S12')}[key]
        art = Image.open(next((ROOT/'output/imagegen/02-全套卡牌/无字插画').glob(src+'-*'))).convert('RGB')
        art = ImageOps.fit(art,(600,600),Image.Resampling.LANCZOS)
        art = ImageOps.colorize(art.convert('L'),'#100c1b','#ffffd9',tint,midpoint=112)
        im = asset('cards/'+frame)
        mask = Image.new('L',(600,900))
        draw = ImageDraw.Draw(mask)
        draw.rounded_rectangle((31,31,568,579),62,fill=255)
        draw.rectangle((0,0,135,138),fill=0)
        from PIL import ImageFilter
        layer = im.copy()
        layer.paste(art,(0,0))
        im = Image.composite(layer,im,mask.filter(ImageFilter.GaussianBlur(6)))
    else:
        im = asset('cards/'+key)
    # Empty the printed text region with a mirrored sample of the original parchment.
    # Preserve the flourishes, ink border, art and type ribbon.
    paper = asset('ui/paper').crop((170,155,650,338))
    im.paste(paper,(60,649))
    ImageDraw.Draw(im).line((90,720,510,720),fill='#b08450',width=2)
    im.paste(paper.crop((0,0,140,37)),(230,830))
    return im


def graphics():
    bg = asset('ui/battle')
    bg.alpha_composite(asset('ui/frame'))
    images = {'board':webp(bg.convert('RGB'),1920,84)}
    for key, width in [('hero_enemy',240),('hero_player',240),('unit_enemy',205),('unit_player',205),
                       ('hp_enemy',64),('hp_player',64),('plate_red',270),('plate_teal',190),('plate_wine',176),
                       ('back',124),('book',105),('pause',93),('music',93),('muted',93),('x',86),('hourglass',244),
                       ('mana0',39),('mana1',39),('paper',940),('stock',158)]:
        images[key] = webp(asset('ui/'+key),width,81)
    for key in IDS:
        if key.startswith('P') or key=='S12':
            images['face_'+key] = webp(asset('ui/face_'+key),116,82)
        images[key] = webp(card(key),202,68)
    return images


def make_font(text):
    font = TTFont(ASSETS/'ui/formation.ttf',recalcTimestamp=False)
    sub = subset.Subsetter()
    sub.populate(text=''.join(sorted(set(text))))
    sub.subset(font)
    font.flavor='woff'
    buf=BytesIO()
    font.save(buf)
    return encode(buf.getvalue())


def build():
    js = '\n'.join((HERE/f'{s}.js').read_text('utf8') for s in ('feedback','battle','paint','main'))
    meta = {key:{k:v for k,v in DATA[key].items() if k in ('id','name','cost','type','target','attack','health','effect')} for key in IDS}
    data = json.dumps(meta,ensure_ascii=False,separators=(',',':'))
    images = graphics()
    head = (HERE/'shell.html').read_text('utf8')
    font = make_font(js+data+head)
    html = head.replace('@FONT@',font).replace('@LICENSE@',(ASSETS/'NotoSerifSC-OFL.txt').read_text('utf8'))
    html = html.replace('@CARDS@',data).replace('@IMAGES@',json.dumps(images,separators=(',',':'))).replace('@GAME@',js)
    doc = html.encode('utf8')
    print('image base64',sum(map(len,images.values())),'font',len(font),'js',len(js.encode('utf8')),'HTML',len(doc))
    assert len(doc)<1_000_000, 'Single HTML budget exceeded'
    assert not re.search(r'<(?:script|img|link)\b[^>]*(?:src|href)=["\'](?!data:)',html)
    OUT.mkdir(parents=True,exist_ok=True)
    (OUT/'index.html').write_bytes(doc)
    with ZipFile(ZIP,'w',compression=ZIP_DEFLATED,compresslevel=9) as z:
        z.writestr('index.html',doc)
    print('zip',ZIP.stat().st_size)

if __name__=='__main__':
    build()

