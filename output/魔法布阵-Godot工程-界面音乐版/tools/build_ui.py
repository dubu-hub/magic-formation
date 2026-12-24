"""Export the existing layered illustrations and reusable UI pieces for Godot.

Run with Python 3.12, Pillow, numpy, skia-python, fonttools and the same fonts as
本地生图/界面排版源稿. No rendered mockup or sample player data is used at runtime.
Use --font alone after adding Chinese text to the game.
"""
from pathlib import Path
from copy import deepcopy
import math
import sys
import wave

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

PROJECT = Path(__file__).resolve().parents[1]
OUT = PROJECT / 'assets' / 'ui'
OUT.mkdir(parents=True, exist_ok=True)


def font():
    # A static subset keeps the display typeface small. The game's regular Noto
    # Sans is the fallback for text not known at build time.
    source = TTFont('C:/Windows/Fonts/NotoSerifSC-VF.ttf', recalcTimestamp=False)
    text = ''.join(chr(i) for i in range(32, 127)) + '×·—…「」＋－，。！？：、‹›'
    for path in [*PROJECT.glob('scripts/*.gd'), PROJECT/'data/cards.json']:
        text += path.read_text(encoding='utf-8')
    sub = subset.Subsetter()
    sub.populate(text=text)
    sub.subset(source)
    # The same glyph set and metrics keep new screen names and numbers in one family.
    for stem, name, weight in [('formation', 'Formation Serif', 785),
                               ('formation_text', 'Formation Text', 620)]:
        face = instantiateVariableFont(deepcopy(source), {'wght': weight}, inplace=True)
        for i, value in [(1, name), (2, 'Regular'), (4, name), (6, name.replace(' ', ''))]:
            face['name'].setName(value, i, 3, 1, 1033)
        face.save(OUT / (stem + '.ttf'))


if __name__ == '__main__' and '--font' in sys.argv:
    font()
    sys.exit()

import numpy as np
from PIL import Image, ImageDraw
sys.path.insert(0, str(PROJECT.parent / '本地生图' / '界面排版源稿'))
import paint as p
import ui
import board as b
import economy as e
import extras


def begin(w=1920, h=1080, seed=72):
    p.W, p.H = w, h
    p.init(seed)


def export(name, background=False):
    im = p.snap().resize((p.W, p.H), Image.Resampling.LANCZOS)
    if background:
        im = im.convert('RGB')
    im.save(OUT / (name + '.webp'), quality=95, lossless=not background, method=4)
    print(name, flush=True)


def backgrounds(wide=False):
    # Capture only the illustration layers. All interactive widgets stay live in Godot.
    import json
    layers = {}
    folder = OUT / 'wide'
    def cut(name):
        if not wide:
            return
        folder.mkdir(exist_ok=True)
        im = p.snap().resize((p.W, p.H), Image.Resampling.LANCZOS)
        bounds = im.getbbox()
        layers[name] = list(bounds[:2])
        im.crop(bounds).save(folder / (name+'.webp'), quality=95, method=4)
        p.cv.clear(0x00000000)
        print(name, flush=True)

    def finish(name, layer='center'):
        if wide:
            cut(name+'_'+layer)
        else:
            export(name, True)

    begin()
    e.menu(background_only=True, split=cut)
    finish('home', 'right')

    begin(seed=34101)
    e.scene('alley1', top='100c21bd', bottom='1d0b15ff', alpha=.07)
    e.rect(36,143,1879,1047,e.grad((0,175),(0,1029),'160e1c00','1b0c1724','1a0a17b4','1f0f18e3',t=[0,.26,.6,1]))
    e.glow(251,471,510,'f68b25',.33); e.glow(1158,432,425,'ffb245',.25)
    cut('shop_bg')
    e.shelf(642,748,1060)
    for x in (300,642,984):
        e.glow(x,600,299,'ff9f24',.44,.85); e.ell(x,741,153,14,'170c14',a=.91,bl=6)
    cut('shop_left')
    e.backplate(1514,588,589,755,'572122','e4aa59',14); e.folio(1233,222,563,728)
    for j in (0,1):e.mail_art(1378,438+284*j,j==1)
    e.decorate(1514,553,454,'8e5427'); e.stroke(1272,862,1757,862,'90612f',1,.86)
    finish('shop', 'right')

    begin(seed=2891)
    e.scene('counter0','130d1ad4','1e0d18ec',.36)
    cut('tasks_bg')
    e.glow(430,566,500,'f28224',.49); e.arched_owl(152,176,.926)
    e.shelf(446,887,658); e.letter(383,803,267,False,-13); e.letter(521,815,282,False,8)
    for sd in (-1,1):e.wing(448+sd*129,978,sd,111,'c78c54')
    cut('tasks_left')
    e.backplate(1303,585,964,762,'662126','e2ae64',20); e.folio(836,216,934,735,.27)
    for i,(ic,col) in enumerate([('cup','592328'),('cards','234350'),('wand','274d40')]):
        y=382+185*i
        e.medallion(956,y,48,col,'ddac65',4); e.icon(956,y,ic,52)
        e.stroke(1223,y+22,1223,y+55,'9b6433',1.6,.7); e.coin(1270,y+37,22)
        if i<2:
            for sd in (-1,1):e.stroke(1303+sd*14,y+94,1303+sd*399,y+94,'8d5929',1.3,.67)
            e.star(1303,y+94,10,'905126',1,45,1)
    finish('tasks', 'right')

    begin(seed=4806)
    e.scene('counter0','110c1abc','220d1dea',.39)
    cut('deck_bg')
    e.folio(54,203,643,687,.16); e.folio(714,203,1151,687,.12)
    e.backplate(960,978,1816,116,'5a291d','dcad63',9)
    for i in range(1,6):e.stroke(334+i*255,970,334+i*255,998,'dda865',1.15,.66)
    finish('deck', 'center')

    begin(seed=7710)
    e.opening_sky(show_heading=False); e.light_streams()
    if not wide: export('pack',True)
    for royal in (() if wide else (False,True)):
        for part in ('back','front'):
            begin(760,470)
            e.letter(380,320,337,royal,0,True,part)
            if part=='back':
                e.glow(380,223,358,'ffae38',.79,.25,e.plus)
                e.save(-580,-485); e.burst(); e.pop()
            export(('royal_' if royal else 'normal_')+part)

    begin(seed=105)
    e.sky(.65); e.rect(0,0,1920,1080,'18101b87'); e.glow(567,522,603,'fa8b1b',.69)
    cut('result_bg')
    e.prize(); cut('result_left'); e.folio(1004,225,732,690,.31)
    for i in (0,1):
        y=368+i*105
        e.medallion(1107,y,30,['58222d','1e4c48'][i]); e.icon(1107,y,'cup' if not i else 'wand',31)
        e.coin(1525,y,23)
    e.stroke(1084,421,1656,421,'9a612e',1.4,.56)
    e.decorate(1370,548,618,'8c5123'); e.coin(1453,624,36,True)
    e.rect(1101,695,1640,756,e.grad((1101,715),(1640,715),'a56a1c00','b57b314a','ba702744','bb721d00'),rr=9)
    finish('result', 'right')

    begin(seed=3318)
    e.sky(.89); e.rect(0,0,1920,1080,'170b1d83'); cut('ranking_bg'); extras.trophy()
    cut('ranking_left')
    b.parchment(871,208,870,756,1)
    for y in (349,355):e.stroke(934,y,1680,y,'945924',1.6)
    for j in range(4):e.stroke(950,455+96*j,1665,455+96*j,'9c6736',1.3,.59)
    e.decorate(1306,863,486,'975e2f')
    finish('ranking', 'right')

    begin(seed=3219)
    b.desk(); cut('desk'); b.pagebook(118,210,1684,749); extras.manual_diagram()
    for x in (533,1385):
        for side in (-1,1):e.decorate(x+side*229,284,172,'9b612e')
    for j,ic in enumerate(('cards','wand','book','cup')):
        y=386+128*j
        e.medallion(1103,y+22,38,['653038','284250','2b5244','663225'][j]); e.icon(1103,y+22,ic,42)
        if j<3:e.stroke(1173,y+89,1709,y+89,'9b6538',1.2,.53)
    finish('guide', 'center')

    begin(seed=790)
    if not wide: b.desk()
    b.pagebook(118,243,1684,733)
    for sd in (-1,1):
        e.decorate(960+sd*543,912,406,'926333')
        for x in (530,1390):e.decorate(x+sd*210,298,180,'965f2e')
    finish('album', 'center')

    begin(seed=44)
    if not wide: b.desk()
    b.playmat(preview=False)
    cut('battle_center')
    b.parchment(71,184,282,557,1); b.decorate(212,624,207,'976231')
    cut('battle_left')
    b.decorate(1711,376,258); b.glow(1711,545,198,'ee8226',.47)
    finish('battle', 'right')


    if wide:
        (PROJECT / 'data' / 'layers.json').write_text(json.dumps(layers, indent=2), 'utf8')


def pieces():
    begin(); ui.border(); export('frame')
    begin(250,38); e.wing(9,19,1,230); export('wing')
    begin(264,124); e.backplate(143,62,213,64,'301724','b98341',31); e.coin(65,61,41,True)
    e.gem(222,62,4,7,'efbb63'); e.star(222,62,10,'ffeaae'); export('balance')
    begin(110,110); e.coin(55,55,40,True); export('coin')
    begin(262,117); e.panel(131,58,222,77,'852724',False)
    for sd in (-1,1): e.gem(131+sd*82,58,4.5,7.7,'ffdc8b')
    export('price')
    begin(680,780); e.glow(340,386,330,'e6962d',.64,1.14)
    e.dust(79,(166,156,511,606),[e.L,e.G,'fc9d1c'],(.72,2.35),(.45,.97),.15)
    export('legend_aura')
    begin(96,96); e.sparkle(48,48,29,'fff3be'); export('twinkle')
    begin(1000,780); e.folio(36,36,928,700,.18); export('paper')
    begin(226,102); e.ell(113,51,98,43,None,'316453',3.3,.95); e.ell(113,51,91,37,None,'316453',1.3,.98)
    for sd in (-1,1):e.star(113+sd*70,51,8,'30634d')
    export('stamp')
    begin(92,130); e.save(46,12)
    d='M-32 -5 L32 -5 32 99 0 81 -32 99Z'; e.draw(d,'32111b','39141b',6,bl=3)
    e.draw(d,e.grad((-32,0),(31,0),'641421','a63220','83202a','55111c'),e.brass(-28,0,25,73),3.7)
    e.line('M-25 0 L-25 87 0 73 25 87 25 0','ffda83',1.2); e.pop(); export('ribbon')
    for j,color in enumerate(('99522a','54505a','7c3d2c')):
        begin(88,88); e.medallion(44,44,28,color,border=2); export('medal'+str(j))
    for name,color in [('red','922925'),('teal','204c47'),('wine','572331'),('blue','284c63'),('plum','5b304a'),('gold','88421e')]:
        begin(320,120); e.panel(160,60,280,80,color,False); export('plate_'+name)
        if name in ('red','teal','wine'):
            begin(480,134); e.panel(240,67,440,94,color,True); export('trim_'+name)
    for name in ('arrow','settings','music','pause','x','cards','book','cup','letter','muted'):
        begin(116,116)
        if name in ('cards','book','cup','letter'):
            ui.medallion(58,58,40,'3e2525')
            if name=='letter':
                ui.save(58,58,-6); ui.rect(-21,-14,21,14,None,e.L,2.3,2)
                ui.line('M-20 -13 L0 2 20 -13 M-20 13 L-5 0 M20 13 L5 0',e.L,2.2); ui.circ(0,1,4,e.L); ui.pop()
            else:ui.icon(58,58,name,40)
        elif name=='muted':
            ui.button(58,58,'music'); ui.line('M40 76 L76 40','431b17',7); ui.line('M40 76 L76 40',e.L,3)
        else:ui.button(58,58,name)
        export(name)
    begin(72,72); ui.icon(36,36,'arrow',36); export('chevron')
    begin(60,60); e.checkmark(30,30,19); export('check')


def battle_pieces():
    begin(400,208); b.target_effect(200,104); export('aim')
    for side in ('player','enemy'):
        friend=side=='player'
        begin(320,222); b.token(160,111,side,friend,None,1,True); export('hero_'+side)
        begin(320,222); b.token(160,111,'P01',friend,None); export('unit_'+side)
        begin(90,100); b.hp(45,50,None,friend); export('hp_'+side)
    # Crop each original illustration around the face, not around the card frame.
    crops=[(406,224,447),(367,206,400),(341,199,390),(408,222,435),
           (418,216,407),(360,206,403),(341,259,402),(322,248,446),
           (365,291,595),(360,197,396),(376,246,474),(354,302,557)]
    for cid,(x,y,size) in [*[(f'P{i+1:02}',c) for i,c in enumerate(crops)],('S12',(352,337,643)),('I09',(352,350,650))]:
        if cid=='P06':  # Standalone duel portrait used by board.preview_tokens().
            im=Image.open(b.assets/'professor.png').crop((142,9,414,281))
        else:
            im=Image.open(next((e.CARDS/'无字插画').glob(cid+'-*.png')))
            left,top=max(0,x-size//2),max(0,y-size//2)
            im=im.crop((left,top,left+size,top+size))
        im=im.resize((192,192),Image.Resampling.LANCZOS)
        mask=Image.new('L',(768,768)); ImageDraw.Draw(mask).ellipse((0,0,767,767),fill=255)
        im.putalpha(mask.resize(im.size,Image.Resampling.LANCZOS)); im.save(OUT/('face_'+cid+'.webp'),quality=95)
    begin(312,312); e.save(156,156,18,.76); b.hourglass(); e.pop(); export('hourglass')
    begin(262,192); b.envelope(131,96,1.02); export('stock')
    for i in (0,1):
        begin(52,64); b.bottle(26,32,bool(i)); export('mana'+str(i))
    begin(152,208); e.save(76,104); e.rect(-56,-86,56,86,'2c1419',rr=9,bl=6)
    e.rect(-54,-87,54,76,e.grad((-50,-82),(50,70),'30665b','0e2e33','15222e'),e.G,3,8)
    e.rect(-48,-81,48,70,None,'cfa569',1.3,4); e.seal(0,-4,35)
    for sd in (-1,1):e.star(0,sd*60,8,e.G)
    e.pop(); export('back')


def click_sound():
    t=np.arange(0,.17,1/22050)
    tone=sum(np.sin(2*math.pi*t*freq) * amp for freq,amp in [(880,.26),(1320,.16),(2220,.07)])
    tone*=np.minimum(1,t/.004)*np.exp(-32*t)*np.minimum(1,(.17-t)/.01)
    with wave.open(str(OUT/'chime.wav'),'wb') as f:
        f.setparams((1,2,22050,0,'NONE','not compressed')); f.writeframes((tone*32767).astype('<i2').tobytes())


if __name__ == '__main__':
    if '--wide' in sys.argv: backgrounds(True)
    else: backgrounds(); pieces(); battle_pieces(); click_sound(); font()
