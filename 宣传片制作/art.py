from pathlib import Path
import sys
from PIL import Image,ImageOps, ImageFilter,ImageEnhance
R=Path(__file__).resolve().parent.parent
sys.path.insert(0,str(R/'本地生图'/'界面排版源稿'))
import paint as p, economy as e
art=R/'宣传片制作/cut/public/art'; art.mkdir(exist_ok=True)
e.init(119); x=960
e.winged_mark(x,244)
e.label(x,386,'霍格沃茨决斗俱乐部',33,'ffe5a7','serif',8,3,650)
for i,a in enumerate('魔法布阵'):
    e.save(x+[-283,-95,93,278][i],[534,542,539,526][i],[-5,1,-3,4][i]);z=[190,164,164,191][i]
    e.label(0,7,a,z,'56261d','serif',0,4,900,2)
    e.label(0,0,a,z,['fff4c2','f7d38a','f1ba55','ffde91','d69241'],'serif',0,0,880,.4);e.pop()
for xx,yy in [(128,458),(421,409),(644,532),(851,409)]:e.sparkle(xx+470,yy+63,17,'fff8c4')
e.decorate(x,675,625)
im=p.snap();im=im.crop(im.getbbox());im.save(art/'logo.png');print(im.size,flush=True)
e.init(119);e.orbit(960,540,476,'efc87a',.75,120);e.circ(960,540,526,None,'e3bb71',1.25,.52)
im=p.snap();im=im.crop((840,0,3000,2160)).resize((1240,1240),Image.Resampling.LANCZOS);im.save(art/'ring.png')
castle=ImageOps.fit(Image.open(R/'本地生图/界面素材/castle2.png').convert('RGB'),(1920,1080),method=Image.Resampling.LANCZOS);castle.save(art/'castle.jpg',quality=97)
for id in 'P01 P02 P03 P05 P06 P11 M01 I03 S03 S04 S01 S12 P09 P07 S05 S07'.split():
    src=next((R/'output/imagegen/02-全套卡牌/卡牌').glob(id+'-*.png'))
    img=Image.open(src).convert('RGBA');img.thumbnail((780,1170),Image.Resampling.LANCZOS);img.save(art/(id+'.webp'),quality=96,method=3)
    bg=ImageOps.fit(img.convert('RGB').crop((65,95,715,710)),(960,540)).filter(ImageFilter.GaussianBlur(16));bg.save(art/(id+'bg.jpg'),quality=90)
    print(src.name,flush=True)
