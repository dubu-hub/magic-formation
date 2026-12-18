# Three native game-key-art layouts. Source paintings, cards, lettering and die-work are all from this project.
import os,sys,math,random,io
from pathlib import Path
import numpy as np
from PIL import Image,ImageEnhance,ImageOps,ImageFilter,ImageDraw,ImageCms
D=Path(__file__).resolve().parent; R=D.parent; OUT=R/'output/宣传片/封面'; TMP=D/'work/cover'; OUT.mkdir(parents=True,exist_ok=True);TMP.mkdir(parents=True,exist_ok=True)
sys.path.insert(0,str(R/'本地生图/界面排版源稿'))
import paint as p, economy as e
from paint import init,save,pop,glow,circ,ell,rect,rad,grad,gem,line,brush,draw,star,sparkle,dust,stroke,ch,U,R as rand,plus,screen,pi,cos,sin,s,path
from ui import image, label, decorate
from functools import lru_cache
A=R/'本地生图/界面素材'; C=R/'output/imagegen/02-全套卡牌/卡牌'
@lru_cache(None)
def src(f):return Image.open(f).convert('RGBA')
@lru_cache(None)
def card(id):
    im=src(next(C.glob(id+'-*.png')));im=ImageEnhance.Color(im).enhance(1.11);im=ImageEnhance.Contrast(im).enhance(1.045)
    return im
@lru_cache(None)
def painted_sky():
    bg=src(A/'castle2.png').crop((0,0,888,181)).convert('RGB');bg=ImageEnhance.Contrast(bg).enhance(1.49);bg=ImageEnhance.Color(bg).enhance(1.45);return bg

def castle(name,xx,yy,ww,flip=False,rise=.24):
    im=src(A/f'{name}.png').convert('RGB');im=ImageEnhance.Contrast(im).enhance(1.24);im=ImageEnhance.Color(im).enhance(1.26)
    if flip:im=ImageOps.mirror(im)
    y=np.arange(im.height)[:,None]/im.height;x=np.arange(im.width)[None,:]/im.width
    a=np.clip((y-.008)/rise,0,1);a=a**2*(3-2*a)
    a=a*np.clip(x/.17 if xx>1 else 1,0,1)*np.clip((1-x)/.13 if xx+ww<W-1 else 1,0,1)
    a=a*np.clip((1-y)/.16 if yy+ww*im.height/im.width<H-1 else 1,0,1)
    im.putalpha(Image.fromarray(np.uint8(a*np.ones((im.height,im.width))*255)));image(im,xx,yy,ww)

def bg(fmt):
    rect(0,0,W,H,'100b1d');image(painted_sky(),0,0,W,H*.82,.85)
    rect(0,0,W,H,grad((0,0),(0,H),'09081fc0','0f143666','1515309a','0b0820ff',t=[0,.28,.53,.82]))
    if fmt=='16x9':
        castle('castle2',-10,413,1360);castle('castle2',740,-45,1410,True,.4)
        rect(0,0,W,H,grad((0,0),(0,H),'0b0b2200','1d142f20','170e1cc2',t=[0,.78,1]))
        glow(150,923,520,'ff9130',.51,.39);glow(600,798,355,'ff903f',.38,1)
        glow(1178,295,620,'3881cb',.54);glow(1650,550,526,'ff731c',.72)
        glow(510,304,574,'2d5192',.35,.92)
    elif fmt=='4x3':
        castle('castle2',-199,123,2060,False,.28)
        glow(209,698,441,'ff7819',.51);glow(1400,630,492,'e7702b',.46);glow(788,555,739,'178bfc',.6)
        rect(0,0,W,H,grad((0,0),(0,H),'0a0c2200','0c061600','080315d4',t=[0,.68,1]))
    else:
        castle('castle2',-462,240,1900,False,.29)
        rect(0,0,W,H,grad((0,0),(0,H),'06102233','0e122000','1e0c1800','0d0619ff',t=[0,.39,.67,.82]))
        glow(27,924,330,'ffa12d',.74,.91);glow(1011,913,446,'ff8837',.56);glow(510,704,649,'136ddb',.54)
    # Real sky under a thin midnight glaze.
    rect(0,0,W,H,rad(W*.51,H*.52,max(W,H)*.72,'190b1800','0a072000','0a0619ee',t=[0,.41,.91]));
    dust(int(.00028*W*H),(0,0,W,H),['ffdfa2','ffe8ba','a3dcff','ffc876','ffffff'],(.3,1.64),(.21,.97),.034)
    dust(int(.00013*W*H),(0,.53*H,W,H),['ffe591','f39732','ffcb62','ffa94b'],(.45,2.06),(.28,.98),.043)

def astrolabe(x,y,r,strength=.42,rot=-9):
    save(x,y,rot,r/350)
    e.orbit(0,0,350,'eac380',strength,144)
    for rr,alpha in ((278,.37),(287,.36),(366,.76),(373,.34)):
        circ(0,0,rr,None,'ffe2ae',.95,alpha*strength)
    for i in range(12):
        save(0,0,i*30);gem(0,-366,3.7,9.4,'ffdc86',a=strength);star(0,-366,16,'ffda89',strength)
        line('M-44 -283 Q0 -304 44 -283','efb765',1,.8*strength)
        circ(0,-287,6.7,None,'fbcd86',1,strength);circ(0,-287,2,'ffe79e',a=strength);pop()
    pop()

def tail(d,count=220,hue='ff9b26',w=2.2,scatter=23,light=.96):
    # Fine foil filaments woven around the cards, with off-axis embers.
    m=s.PathMeasure(path(d),False);L=m.getLength()
    for width,blur,alpha in [(w*13,w*6,.15),(w*4,w*1.9,.39),(w*1.22,w*.46,.54)]:line(d,hue,width,alpha*light,blur,plus)
    brush(d,'fff2ad' if hue=='ff9b26' else 'd8ffff',w,light,.04,.05)
    for j in range(count):
        t=rand();pt,tn=m.getPosTan(t*L);k=random.gauss(0,scatter)*(.25+.75*rand());x=pt.x()-tn.y()*k;y=pt.y()+tn.x()*k
        r=U(.38,2.24);a=U(.38,.99)*light;cl=ch([hue,'fffbce','ffdc70','ffd44f','fffbe1'] if hue=='ff9b26' else [hue,'f6ffff','abecff'])
        if rand()<.028:sparkle(x,y,U(4,13),cl,a)
        elif rand()<.09:
            dx=tn.x()*r*U(1.3,4.8);dy=tn.y()*r*U(1.3,4.8);stroke(x,y,x+dx,y+dy,cl,r*.86,a)
        else:circ(x,y,r,cl,a=a)

def flare(x,y,r=29,c='ffe499'):
    glow(x,y,r*3.9,'ff8424',.47,.89,plus);glow(x,y,r*2.4,c,.64,.38,plus);sparkle(x,y,r,c);star(x,y,r*1.55,'fff7c6',.85,90,.19);star(x,y,r*1.02,'ffffee',.94,0,.28)

def owl(x,y,w,deg,version='A',mir=False):
    im=src(A/('bird'+version+'-cut.png'));h=im.height/im.width*w
    glow(x,y,w*.74,'82bfff',.36,.65);save(x,y,deg,-1 if mir else 1,1)
    image(im,-w/2,-h/2,w,shadow=6,offset=(3,9));pop()

def logo(x,y,sw,emblem,sy,base=True,crest=.82):
    # The actual logo and title forms, set with the repo's art director functions.
    save(x,y,0,sw/780)
    for dx,dy,xx,yy in [(0,-65,489,258),(0,-34,395,180)]:
        ell(dx,dy,xx,yy,rad(0,-35,468,'090720bf','100b22b4','0e0b1f00',t=[0,.35,1]),bl=26)
    glow(-7,23,431,'bd5429',.21,.32)
    if emblem:
        save(0,emblem,0,crest);glow(0,0,175,'f38823',.27,.91);e.winged_mark(0,0);pop()
    for sd in [-1,1]:
        save(0,sy,0,sd,1);brush('M220 0 L335 0','f1c67a',1.6,.94,.97,0);gem(215,0,5,5,'ffdd92');gem(229,0,4.5,2.7,'efc070');pop()
    label(0,sy,'霍格沃茨决斗俱乐部',34,'ffedbc','serif',9.2,2.8,720)
    for i,a in enumerate('魔法布阵'):
        save([-283,-95,93,278][i],[0,8,5,-8][i],[-5,1,-3,4][i]);z=[190,164,164,191][i]
        label(0,9,a,z,'290f17','serif',0,4,900,3.0)
        label(0,6,a,z,'893c1b','serif',0,1,900,2)
        label(0,0,a,z,['fffadb','ffdf95','efb44c','ffe39d','d28a31'],'serif',0,0,880,.55);pop()
    for xx,yy,n in [(-362,-13,20),(-69,-62,17),(154,61,16),(361,-62,18)]:sparkle(xx,yy,n,'fffee2')
    if base:decorate(0,141,470 if H>W else 605,'f7ce83');flare(0,141,13)
    pop()

def foil_card(k,x,y,w,rot,side):
    save(x,y,rot);h=w*1.5
    for offset,bl,alpha in [(20,20,.72),(12,8,.82)]:rect(-w*.5-2,-h*.5+offset,w*.5+3,h*.5+offset,'090414',rr=w*.054,a=alpha,bl=bl)
    rect(-w*.5,-h*.5,w*.5,h*.5,None,'ffc355',4,rr=w*.052,a=.9,bl=5)
    for j in [6,4,2]:rect(-w*.5,-h*.5+j,w*.5,h*.5+j,'5f2f16','b87830' if j==4 else '522019',1.7,rr=w*.054)
    image(card(k),-w*.5,-h*.5,w,h)
    save();mask=s.Path();mask.addRoundRect(s.Rect.MakeLTRB(-w*.498,-h*.498,w*.498,h*.498),w*.052,w*.052);p.cv.clipPath(mask,doAntiAlias=True)
    if side:
        rect(-w*.5,-h*.5,w*.5,h*.5,grad((-side*w*.49,0),(side*w*.49,0),'11091ba5','170b1b0b','190a1100',t=[0,.42,1]))
        rect(-w*.5,-h*.5,w*.5,h*.5,grad((0,h*.14),(0,h*.50),'2b123400','3d182723','43111c5a'))
    else:
        glow(w*.36,-w*.24,w*.47,'6adfff',.21,.89,plus)
    rect(-w*.495,-h*.497,w*.493,h*.497,None,grad((-w*.31,-h*.5),(w*.22,h*.5),'ffffff','ffcd72','995024','ffc463','ffefbd'),1.65,w*.052)
    pop()
    if side<0:
        flare(-.35*w,-.75*w,16);glow(-.34*w,-.395*w,124,'ffb331',.36,.9,plus)
    if side>0:flare(.475*w,-.674*w,19)
    if not side:flare(.29*w,-.75*w,22);sparkle(-w*.488,w*.09,21,'ffebaf');sparkle(w*.49,-w*.29,15,'dbfaff')
    pop()

def fan(x,y,scale,rot=0):
    save(x,y,rot,scale)
    glow(0,229,714,'fa8021',.83,.68,plus);glow(0,-182,588,'4587ed',.51,.79,plus)
    astrolabe(0,5,479,.56,4)
    for j in range(62):
        ang=U(-pi,pi);r=U(481,688);r2=U(221,325)
        brush([(r2*cos(ang),r2*sin(ang)),(r*cos(ang),.83*r*sin(ang))],ch(['ffd597','fff4c3','fdae35','98daff']),U(.45,2.5),U(.05,.43))
    tail('M-430 317 C-753 43 -274 -196 100 -187 C451 -177 710 12 459 254',347,w=2.1,scatter=29)
    tail('M-329 369 C45 490 704 229 529 -82 Q480 -153 392 -175',170,w=1.55,scatter=29)
    foil_card('P01',-272,109,380,-18,-1)
    foil_card('P02',273,109,380,18,1)
    foil_card('P03',0,0,441,0,0)
    glow(-105,427,476,'ff9d2a',.68,.32,plus)
    tail('M-522 158 C-507 493 224 531 496 250 Q573 163 500 51',406,w=3.15,scatter=30)
    tail('M-543 202 C-402 587 364 413 499 248',267,w=1.75,scatter=20)
    tail('M-460 267 C-300 461 334 478 563 141',158,w=1.1,scatter=19,light=.66)
    flare(-308,371,30);flare(386,327,19);flare(128,408,14)
    pop()

def edge():
    # Gilded filigree at the corners, without boxing in the centre of the painting.
    for lr in (0,1):
        for tb in (0,1):
            save(25+lr*(W-50),25+tb*(H-50),0,1-2*lr,1-2*tb)
            for turn in range(2):
                if turn:save(0,0,90,1,-1)
                col=grad((0,0),(408,0),'ffdfa1','d7a45b','e6b76c00')
                brush('M31 0 L415 0',col,1.8,.82,1,0);brush('M48 7 L209 7','fcd492',1.1,.62,1,0)
                line('M0 31 Q29 29 31 0 M10 48 C15 10 75 4 56 33 C43 47 27 24 47 21 M11 61 Q18 50 28 41','ffe0a2',1.65,.87)
                brush('M22 68 Q10 52 34 24','edc887',5,.9);gem(117,0,9,3.2,'ffd681');gem(136,0,4,2,'fde6ac')
                if turn:pop()
            star(5,5,13,'ffe8ae',1,45,1);star(5,5,10,'fff2cf',1,0,1);pop()

def publish(im,fmt):
    for q in [95,94,93,92,91,90,89]:
        buf=io.BytesIO();im.save(buf,format='JPEG',quality=q,subsampling=0,icc_profile=ImageCms.ImageCmsProfile(ImageCms.createProfile('sRGB')).tobytes(),optimize=True)
        if buf.tell() < 1980000: break
    (OUT/('魔法布阵-封面-'+fmt+'.jpg')).write_bytes(buf.getvalue());print('JPEG quality',q,buf.tell(),flush=True)

def build(fmt,w,h,size,seed):
    global W,H;W,H=w,h;p.W,p.H=W,H;init(seed);bg(fmt)
    if fmt=='16x9':
        astrolabe(460,418,378,.45,-9)
        tail('M-67 928 C11 1061 610 1098 896 845 C1169 605 864 346 794 254',320,w=1.4,scatter=22,light=.71)
        owl(924,195,349,7,'A');fan(1375,497,.922,3);logo(458,449,816,-255,-137)
    elif fmt=='4x3':
        astrolabe(800,337,402,.4,-9)
        tail('M-37 857 C168 1132 587 914 667 647 C747 380 1140 355 1601 712',230,w=1.42,scatter=22,light=.86)
        fan(796,747,.905,-2);logo(800,296,844,-203,-128,False,.491);owl(223,282,346,2,'A')
    else:
        astrolabe(600,405,452,.44,-12)
        tail('M-58 1414 C335 1695 1451 1169 1077 716 Q939 549 695 643',309,w=1.7,scatter=32,light=.8)
        fan(604,1006,.995,-1.9);logo(600,423,953,-228,-128,True,.745);owl(191,699,300,5,'A')
    edge()
    im=p.snap().convert('RGB').resize(size,Image.Resampling.LANCZOS)
    im=im.filter(ImageFilter.UnsharpMask(radius=1.14,percent=40,threshold=4))
    data=np.array(im).astype('f');data+=p.rand.normal(0,1.42,im.size[::-1])[:,:,None];im=Image.fromarray(np.uint8(np.clip(data,0,255)))
    im.save(TMP/(fmt+'.png'),compress_level=2)
    publish(im,fmt)
    im.thumbnail((1180,1030),Image.Resampling.LANCZOS);im.save(TMP/(fmt+'.jpg'),quality=95,subsampling=0);print(fmt,flush=True)
if __name__=='__main__':
    for args in [('16x9',1920,1080,(2560,1440),551),('4x3',1600,1200,(2560,1920),112),('3x4',1200,1600,(1920,2560),617)]:
        if len(sys.argv)==1 or args[0] in sys.argv:build(*args)
