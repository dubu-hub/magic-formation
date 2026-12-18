from pathlib import Path
from PIL import Image
import csv, json, sys
root = Path(__file__).resolve().parents[2]
project = root / 'godot'
sys.path.insert(0, str(root / '本地生图'))
import creature_cards as creatures

# Leave unrelated WebPs untouched for a token-only art refresh.
creatures_only = '--creatures-only' in sys.argv
cards_dir = root / 'output' / 'imagegen' / '02-全套卡牌'
source_cards = cards_dir / '卡牌'
out_cards = project / 'assets' / 'cards'
with (cards_dir / '卡牌索引.csv').open('r', encoding='utf-8-sig', newline='') as f:
    rows = list(csv.DictReader(f))
card_data=[]
for row in rows:
    cid=row['编号']; cost=int(row['费用']); category=row['分类']
    revised = cid in creatures.MAIN_LINES
    if revised or not creatures_only:
        folder = creatures.DEFAULT_SET / '关联主卡' if revised else source_cards
        img=Image.open(folder / row['成图文件名']).convert('RGBA')
        img.thumbnail((600,900), Image.Resampling.LANCZOS)
        img.save(out_cards / f'{cid}.webp', 'WEBP', quality=93, method=6)
    if revised:
        row['大纲效果原文'] = ''.join(creatures.MAIN_LINES[cid])
    card_data.append({
        'id':cid,'name':row['卡名'],'category':category,'type': {'伙伴卡':'character','咒语卡':'spell','魔药卡':'potion','物品卡':'item'}.get(category,'unknown'),
        'cost':cost,'target':row['目标'],'effect':row['大纲效果原文'],'legend':cid in ('P11','I06'),
        'rarity':'legendary' if cid in ('P11','I06') else 'common',
        'attack': max(1,(cost+1)//2) if category=='伙伴卡' else 0,
        'health': cost+2 if category=='伙伴卡' else 0,
        'art':f'res://assets/cards/{cid}.webp'
    })
# The original illustration index predates Appendix D. Keep its three local additions
# when rebuilding the original set or refreshing just the creature pool.
current = project/'data'/'cards.json'
if current.exists():
    known = {card['id'] for card in card_data}
    extra = [card for card in json.loads(current.read_text('utf8'))
             if card['id'] in {'S13','S14','S15'} and card['id'] not in known]
    after_spells = next((i+1 for i, c in enumerate(card_data) if c['id']=='S12'),len(card_data))
    card_data[after_spells:after_spells] = extra
creatures.export_creatures(project)
card_data.extend(creatures.CARDS)
(project/'data'/'cards.json').write_text(json.dumps(card_data,ensure_ascii=False,indent=2),encoding='utf-8')
backgrounds={
 'castle':root/'本地生图'/'界面素材'/'castle2.png',
 'desk':root/'本地生图'/'界面素材'/'desk2.png',
 'arena':root/'本地生图'/'界面素材'/'stone.png',
 'shop':root/'本地生图'/'界面素材'/'加隆'/'alley0.png',
 'counter':root/'本地生图'/'界面素材'/'加隆'/'counter0.png',
 'map':root/'本地生图'/'界面素材'/'map.png',
}
for name, src in ({} if creatures_only else backgrounds).items():
    im=Image.open(src).convert('RGB'); im.thumbnail((1920,1080),Image.Resampling.LANCZOS)
    im.save(project/'assets'/'backgrounds'/f'{name}.webp','WEBP',quality=82,method=6)
print(f'Exported {len(card_data)} cards; total art bytes = {sum(p.stat().st_size for p in out_cards.glob("*.webp")):,}')
