"""December 17 press images. Reuse the established printing plates and illustrations, not screenshots."""
from pathlib import Path
from functools import lru_cache
import sys,io,math,random,zipfile
import numpy as np
from PIL import Image,ImageOps,ImageEnhance,ImageFilter,ImageDraw,ImageCms,ImageFont
BASE=Path(__file__).resolve().parent
R=BASE.parent.parent
sys.path.insert(0,str(BASE.parent))
import covers as cv
from covers import p,e,src,s,save,pop,rect,glow,ell,circ,brush,line,gem,grad,rad,dust,star,draw,stroke,sparkle,image,label,decorate,plus,screen,flare,tail,owl,astrolabe,U,ch,pi,sin,cos
A=BASE.parent/'cut/public/update1217'
UI=R/'godot/assets/ui'
BEASTS=R/'output/imagegen/04-神奇动物衍生池'
WORK=BASE/'keyart';WORK.mkdir(exist_ok=True)
OUT=R/'output/宣传片/12月17日更新'; OUT.mkdir(exist_ok=True)
ICC=ImageCms.ImageCmsProfile(ImageCms.createProfile('sRGB')).tobytes()
GOLD=['fffee0','ffe3a3','ffcf73','fff5be','df9748']
PAPER=['fffdeb','fff5d7','ffe3a8']
@lru_cache(None)
def card(key):
    if key in ('S13','S14','S15'): f=R/f'godot/assets/cards/{key}.webp'
    else:
        where=BEASTS/'卡牌' if key.startswith('C') else BEASTS/'关联主卡' if key in ('P05','P08','S12') else cv.C
        f=next(where.glob(key+'-*.png'))
    im=Image.open(f).convert('RGBA')
    return ImageEnhance.Contrast(ImageEnhance.Color(im).enhance(1.107)).enhance(1.04)
cv.card=card

def init(w,h,seed):
    cv.W=p.W=w;cv.H=p.H=h;p.init(seed)

def jpeg(im,out,budget=1980000,qstart=96):
    for q in range(qstart,74,-1):
        buf=io.BytesIO();im.save(buf,format='JPEG',quality=q,subsampling=0,icc_profile=ICC,optimize=True)
        if buf.tell()<budget:break
    assert buf.tell()<budget
    out.write_bytes(buf.getvalue());print(out.name,im.size,'Q',q,buf.tell(),flush=True)

def lettering(x,y,text,sz,space=2,cols=GOLD,weight=890,shadow=4,font='serif'):
    label(x,y+shadow,text,sz,'220f18',font,space,shadow*.59,weight,sz*.025)
    label(x,y+shadow*.46,text,sz,'7b3d22',font,space,0,weight,sz*.017)
    return label(x,y,text,sz,cols,font,space,0,weight,.36)

def flanked(x,y,text,sz,spacing=5,d=98):
    w=label(x,y,text,sz,'fff1c9','serif',spacing,2.2,760)
    for sign in (-1,1):
        save(x+sign*(w*.5+23),y,0,sign,1)
        gem(0,0,6,6,'ffdf9a');gem(15,0,5,2.4,'f7cf83');brush([(6,0),(d,0)],'ffda8d',1.84,1,.75,0);pop()

def title(x,y,sw,emblem,sy,crest=.63,txt='12 月 17 日更新'):
    save(x,y,0,sw/780)
    for dy,xx,yy in [(-65,525,254),(-34,447,173)]:
        ell(0,dy,xx,yy,rad(0,-35,520,'090720e0','100b22da','0e0b1f00',t=[0,.36,1]),bl=26)
    glow(-7,23,433,'b55429',.26,.34)
    if emblem:
        save(0,emblem,0,crest);glow(0,0,198,'f38823',.34,.87);e.winged_mark(0,0);pop()
    flanked(0,sy,txt,42,6,142)
    for i,a in enumerate('魔法布阵'):
        save([-283,-95,93,278][i],[0,8,5,-8][i],[-5,1,-3,4][i]);z=[190,164,164,191][i]
        label(0,9,a,z,'290f17','serif',0,4,900,3.0)
        label(0,6,a,z,'893c1b','serif',0,1,900,2)
        label(0,0,a,z,['fffadb','ffdf95','efb44c','ffe39d','d28a31'],'serif',0,0,880,.55);pop()
    for xx,yy,n in [(-362,-13,20),(-69,-62,17),(154,61,16),(361,-62,18)]:sparkle(xx,yy,n,'fffee2')
    pop()

def ribbon(x,y,w,h,txt,size,palette,spacing=4):
    # Folded silk ends, metal thread and four-pointed crystals.
    save(x,y);a=w/2;b=h/2
    for side in [1,-1]:
        save(0,0,0,side,1)
        dt=[(a-75,-b+25),(a+69,-b+14),(a+41,8),(a+75,b+23),(a-56,b+13),(a-75,-b+25)]
        draw(dt,grad((a-57,0),(a+65,0),'170c1d',palette[2],palette[1]),'ba864c',1.65,.98)
        line([(a-27,-b+30),(a+53,-b+23)],'edb85f',1.45,.77)
        line([(a-25,b+6),(a+61,b+14)],'edb85f',1.45,.77)
        draw([(a-59,b+14),(a-41,b-18),(a,b-8),(a-59,b+14)],'2c1016','995525',1.22);pop()
    ds=f'M{-a+25} {-b} L{a-25} {-b} Q{a-22} {-b+19} {a} {-b+22} L{a} {b-22} Q{a-22} {b-19} {a-25} {b} L{-a+25} {b} Q{-a+22} {b-19} {-a} {b-22} L{-a} {-b+22} Q{-a+22} {-b+19} {-a+25} {-b} Z'
    draw(ds,'0f0412','0a0712',13,.74,bl=9)
    draw(ds,grad((0,-b),(0,b),*palette),grad((0,-b),(0,b),'ffecac','e5af6a','ae6330','ffdd87'),3.2)
    save(0,0,0,1-14/w,1-13/h);draw(ds,None,'f4bc65',1.22,.75);pop()
    for sgn in (-1,1):
        save(sgn*(a-42),0,0,sgn,1);star(0,0,18,'ffdb89',.95);star(0,0,9,'fff9db',1,45,1);gem(-18,0,3.5,3.5,'ffdc87');pop()
    lettering(0,-1,txt,size,spacing,PAPER,895,3.3)
    sparkle(-a*.72,-b,15,'ffde8a');sparkle(a*.72,b,19,'ffe9ab');pop()
WINE=['461628','8c2732','681624','3c0f21']
TEAL=['143034','146159','0c4544','0b222c']
PLUM=['281338','65225a','461537','200e2d']

def fan(x,y,scale,rot,ids,kind):
    save(x,y,rot,scale)
    tint={'win':('ff9828','428add'),'curse':('ab52f8','ec4245'),'pets':('ff8920','ff5f46')}[kind]
    glow(0,229,702,tint[0],.81,.68,plus);glow(0,-142,583,tint[1],.49,.76,plus)
    for side,color in [(-1,'b05cff' if kind=='curse' else '58bdff'),(1,'5cff9a' if kind=='curse' else 'ffce8b')]:
        glow(side*365,-5,430,color,.53,.98,plus)
    astrolabe(0,14,476,.51,6)
    for j in range(73):
        a=U(-pi,pi);r=U(485,693);r2=U(221,325)
        brush([(r2*cos(a),r2*sin(a)),(r*cos(a),.83*r*sin(a))],ch(['ffd597','fff4c3','fdae35','98daff']),U(.45,2.5),U(.07,.41))
    spread=367 if kind=='curse' else (287 if kind=='win' else 298)
    sidewidth=383 if kind=='curse' else 375
    back=spread+227
    tail(f'M{-back+76} 305 C{-back-199} 43 -274 -202 100 -187 C451 -177 {back+202} 12 {back-47} 237',337,w=2.05,scatter=27)
    tail(f'M-308 383 C45 490 {back+207} 222 {back} -83 Q480 -153 392 -175',170,w=1.55,scatter=29)
    angle=14 if kind=='curse' else 19
    cv.foil_card(ids[0],-spread,95,sidewidth,-angle,-1)
    cv.foil_card(ids[2],spread,95,sidewidth,angle,1)
    cv.foil_card(ids[1],0,0,450,0,0)
    if kind=='win':
        glow(34,-106,178,'60c5ff',.4,.63,plus);sparkle(38,-110,39,'ccefff',.97)
        tail('M-138 -210 Q3 -126 174 -29',32,'6dcaff',w=1.18,scatter=10,light=.72)
    elif kind=='curse':
        for xx,yy,cl in [(-357,57,'cb6bff'),(-14,-168,'ff5555'),(343,19,'6cff8a')]:
            glow(xx,yy,130,cl,.35,.9,plus)
    elif kind=='pets':
        glow(11,-165,156,'ff5716',.45,.81,plus);sparkle(88,-177,27,'ffce54')
    glow(-106,429,489,'ff942a',.62,.32,plus)
    tail(f'M{-back-4} 145 C{-back+5} 518 224 516 {back-15} 236 Q{back+69} 161 {back-10} 56',393,w=3.19,scatter=29)
    tail(f'M{-back-25} 194 C-402 596 365 416 {back-12} 242',268,w=1.84,scatter=23)
    tail(f'M{-back+63} 267 C-300 469 334 487 {back+50} 141',160,'ff9b26' if kind!='win' else '49bfff',w=1.39,scatter=19,light=.78)
    flare(-308,373,29);flare(391,318,17);flare(118,411,15)
    pop()

FORMATS={
 '16x9':(1920,1080,2560,1440,12171,'01-魔法布阵-1血翻盘-16x9.jpg'),
 '4x3':(1600,1200,2560,1920,12172,'02-魔法布阵-三道新咒语-4x3.jpg'),
 '3x4':(1200,1600,1920,2560,12173,'03-魔法布阵-神奇动物-3x4.jpg')}
NEWS='04-魔法布阵-12月17日更新公告一图流.jpg'

def cover(fmt):
    w,h,tw,th,seed,name=FORMATS[fmt];init(w,h,seed);cv.bg(fmt)
    if fmt=='16x9':
        astrolabe(457,407,376,.43,-9)
        tail('M-67 928 C11 1061 610 1098 896 845 C1169 605 864 346 794 254',320,w=1.4,scatter=22,light=.71)
        tail('M839 619 C873 337 1441 202 1921 682',202,'55bbff',w=1.9,scatter=19,light=.75)
        owl(920,180,332,6,'A');fan(1370,495,.923,3,('P03','S07','S01'),'win')
        title(459,407,785,-248,-137,.76);ribbon(460,608,565,139,'1 血翻盘',93,WINE,7)
    elif fmt=='4x3':
        astrolabe(800,325,405,.42,-9)
        glow(412,660,531,'9f49ff',.44);glow(1219,682,520,'1aa072',.41)
        tail('M-55 872 C64 955 259 747 155 617 C40 404 309 311 558 415',231,'b964ff',w=2.55,scatter=22,light=.94)
        tail('M1645 794 C1519 1111 1297 732 1419 552 C1493 426 1286 266 1115 360',212,'58e294',w=2.46,scatter=22,light=.9)
        fan(801,777,.859,-1,('S13','S14','S15'),'curse');owl(251,251,327,5,'A')
        title(800,248,713,-197,-132,.475);ribbon(800,411,567,111,'三道新咒语',73,PLUM,5)
    else:
        astrolabe(600,388,452,.47,-12)
        tail('M-58 1414 C335 1695 1451 1169 1077 716 Q939 549 695 643',309,w=1.7,scatter=32,light=.8)
        glow(502,1170,715,'e25221',.37);glow(1010,781,380,'4bdeee',.32)
        fan(602,1034,.993,-1.7,('C03','C12','C07'),'pets')
        owl(157,750,229,7,'A');title(600,363,888,-232,-132,.64)
        ribbon(600,569,815,151,'12 张神奇动物',90,TEAL,5.5)
    cv.edge()
    im=p.snap().convert('RGB').resize((tw,th),Image.Resampling.LANCZOS)
    im=im.filter(ImageFilter.UnsharpMask(radius=1.08,percent=41,threshold=4))
    a=np.asarray(im).astype('f');a+=p.rand.normal(0,1.17,im.size[::-1])[:,:,None];im=Image.fromarray(np.uint8(np.clip(a,0,255)))
    im.save(WORK/(fmt+'.png'),compress_level=2)
    jpeg(im,OUT/name);im.thumbnail((1216,1120),Image.Resampling.LANCZOS);im.save(WORK/(fmt+'.jpg'),quality=94,subsampling=0)

def sheet():
    im=Image.new('RGB',(1720,458),'#100e1b');x=13
    for fmt,(_,_,w,h,_,fn) in FORMATS.items():
        a=Image.open(OUT/fn);a=a.resize((round(w/h*432),432),Image.Resampling.LANCZOS);im.paste(a,(x,13));x+=a.width+13
    im.save(WORK/'三款封面预览.jpg',quality=95,subsampling=0,icc_profile=ICC)

if __name__=='__main__':
    for fmt in FORMATS:
        if len(sys.argv)<2 or fmt in sys.argv:cover(fmt)
    if all((OUT/v[-1]).exists() for v in FORMATS.values()):sheet()

