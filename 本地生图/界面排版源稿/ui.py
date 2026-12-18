import paint as p
from paint import *
from hour import brass,rivet,hourglass
from PIL import ImageOps
W,H=1920,1080
p.W,p.H=W,H
DIR=PROJ/'output/imagegen/界面重排';DIR.mkdir(exist_ok=True,parents=True)
assets=PROJ/'本地生图/界面素材';samples=PROJ/'output/imagegen/首轮样卡'
G='edc783';B='432719';L='ffe9ad';D='20101a';RUST='842c28';INK='45291c'
def image(im,x,y,w=None,h=None,a=1,shadow=0,offset=(2,9),blend=None):
    if type(im)==str:im=Image.open(assets/(im+'.png'))
    w=w or im.width; h=h or w*im.height/im.width
    if shadow:
        bb=round(4*shadow*im.width/w);mm=ImageOps.expand(im.convert('RGBA').getchannel('A'),border=bb,fill=0).filter(ImageFilter.GaussianBlur(bb/4))
        black=Image.new('RGBA',mm.size,'#100814');black.putalpha(mm);image(black,x+offset[0]-bb*w/im.width,y+offset[1]-bb*h/im.height,w+bb*2*w/im.width,h+bb*2*h/im.height,.92*a)
    arr=np.array(im.convert('RGBA'));sk=s.Image.fromarray(arr,colorType=s.ColorType.kRGBA_8888_ColorType,alphaType=s.AlphaType.kUnpremul_AlphaType)
    p.cv.drawImageRect(sk,s.Rect.MakeXYWH(x,y,w,h),s.SamplingOptions(s.FilterMode.kLinear),pa('ffffff',a=a,blend=blend))
@lru_cache(maxsize=256)
def font(sz,font='serif',weight=750):
    filename={'serif':'NotoSerifSC-VF.ttf','kai':'simkai.ttf','bold':'Source Han Serif SC Heavy (TrueType).ttf','sans':'Noto Sans SC Medium (TrueType).otf','en':'georgiab.ttf','roman':'times.ttf','black':'timesbd.ttf','i':'georgiai.ttf'}[font]
    f=ImageFont.truetype('C:/Windows/Fonts/'+filename,int(sz*2))
    if filename.endswith('VF.ttf'):f.set_variation_by_axes([weight])
    return f

def label(x,y,t,z=30,c=G,k='serif',space=0,sh=0,wt=750,stroke=0,align='c'):
    ff=font(z,k,wt);m=Image.new('L',(round((len(t)+3)*(2*z+space*2)),round(z*4)),0);d=ImageDraw.Draw(m);cur=z
    for a in t:
        d.text((cur,z*2.7),a,font=ff,fill=255,anchor='ls',stroke_width=int(2*stroke)); cur+=d.textlength(a,font=ff)+space*2
    m=m.crop(m.getbbox());w,h=m.width/2,m.height/2
    if align=='l':x+=w/2
    if align=='r':x-=w/2
    if sh:
        under=Image.new('RGBA',m.size,'#35141b');under.putalpha(m)
        image(under,x-w/2,y-h/2+sh,w,h,.92)
    if type(c)!=str:
        col=Image.new('RGB',(1,len(c)));col.putdata([tuple(bytes.fromhex(l)) for l in c]);col=col.resize(m.size,Image.Resampling.BICUBIC)
    else:col=Image.new('RGB',m.size,'#'+c)
    col.putalpha(m);image(col,x-w/2,y-h/2,w,h);return w

def savepage(file):
    im=snap().convert('RGB').resize((W,H),Image.Resampling.LANCZOS);v=np.array(im).astype('f');v+=(p.rand.normal(0,2.1,(H,W))+noise(W,H,2.45)*1.6)[:,:,None];im=Image.fromarray(np.uint8(np.clip(v,0,255)));im.save(DIR/(file+'.png'));im.resize((1248,702),Image.Resampling.LANCZOS).save(DIR/(file+'.jpg'),quality=94,subsampling=0); print(file,flush=True)

def medallion(x,y,r,fill='421924',c='be873a',border=3):
    save(x,y);circ(2,5,r+4,'190e16',bl=4);circ(0,1,r+2,'51281b','30151b',3)
    circ(0,0,r,brass(-r*.76,-r*.79,r*.78,r*.78),'edce87',1.2);circ(0,0,r-border-1,rad(0,-r*.6,2*r,mix(fill,'daa856',.24),fill,mix(fill,'110919',.42)),'583015',1.9);circ(0,0,r-border-4,None,c,1);pop()

def icon(x,y,id,size=35,c=L):
    save(x,y,0,size/40)
    if id=='settings':
        for i in range(8):
            save(0,0,45*i);rect(-3.3,-20,3.3,-12,c,rr=.9);pop()
        circ(0,0,12.6,None,c,5.6);circ(0,0,5,None,c,2)
    if id=='music':
        draw('M-16 -6 L-9 -6 0 -15 0 15 -9 6 -16 6 Z',c);line('M5 -7 Q13 0 5 7 M10 -13 Q24 0 10 13',c,2.7)
    if id=='arrow':line('M3 -13 L-12 0 3 13 M-11 0 L17 0',c,3.3)
    if id=='back':line('M3 -13 L-12 0 3 13 M-11 0 L17 0',c,3.3)
    if id=='book':
        for i in [-1,1]:
            save(0,0,0,i,1);line('M0 13 Q7 9 18 11 L18 -14 Q8 -17 0 -12Z M0 16 Q7 12 21 15 L21 -11 M5 -6 Q10 -8 14 -7 M5 -1 Q10 -3 14 -2',c,2.2);pop()
    if id=='cards':
        save(-6,0,-15);rect(-10,-15,10,15,None,c,2.7,2);pop();save(6,0,11);rect(-10,-14,10,16,'341c20',c,2.6,2);star(0,1,9,c);pop()
    if id=='cup':
        line('M-11 -15 L11 -15 Q11 5 0 6 Q-11 5 -11 -15 Z M0 6 L0 14 M-9 16 L9 16 M10 -10 L18 -10 Q18 1 7 2 M-10 -10 L-18 -10 Q-18 1 -7 2',c,2.7);star(0,-6,5,c)
    if id=='wand':
        for i in [-1,1]:
            save(0,0,0,i,1);draw('M-18 16 L-14 19 14 -13 13 -14Z',c);star(14,-14,7,c);pop()
    if id=='pause':rect(-10,-14,-3,14,c,rr=1);rect(3,-14,10,14,c,rr=1)
    if id=='x':line('M-11 -11 L11 11 M11 -11 L-11 11',c,3)
    pop()

def panel(x,y,w,h,c='842722',stripe=True):
    save(x,y);a=w/2;b=h/2;k=min(21,b*.52)
    d=f'M{-a+k} {-b} L{a-k} {-b} Q{a-k} {-b+k} {a} {-b+k} L{a} {b-k} Q{a-k} {b-k} {a-k} {b} L{-a+k} {b} Q{-a+k} {b-k} {-a} {b-k} L{-a} {-b+k} Q{-a+k} {-b+k} {-a+k} {-b}Z'
    save(0,5);draw(d,'20101b','1d1118',6,bl=5);pop();save(0,5);draw(d,'47221a','6c421e',6);pop()
    draw(d,grad((0,-b),(0,b),mix(c,'ec9d45',.39),c,mix(c,'360c20',.4),mix(c,'bd6532',.26)),brass(-a,-b,a,b),6)
    line(d,'ffe098',1.5)
    save(0,0,0,(w-15)/w,(h-13)/h);line(d,'f9d388',1.55,.92);pop()
    for sd in [-1,1]:
        save(0,0,0,sd,1);xx=a-k-13
        if stripe:
            gem(xx,0,7,10,'ffea97','a25924',1.4);stroke(xx-38,0,xx-12,0,G,1.3);gem(xx-42,0,4.5,2.5,G);circ(xx-52,0,1.6,L)
        pop()
    pop()

def decorate(x,y,w,c=G):
    for side in [1,-1]:
        save(x,y,0,side,1);brush([(15,0),(w*.5,0)],c,2,.97,.66);gem(40,0,6.6,3,c);circ(27,0,1.55,c);line('M10 0 Q28 -9 49 -6 M10 0 Q28 9 49 6',c,1.1);pop()
    star(x,y,12,c);star(x,y,6,c,1,45,1)

def border():
    for lr in [0,1]:
        for tb in [0,1]:
            save(29+lr*(W-58),29+tb*(H-58),0,1-lr*2,1-tb*2)
            line('M0 513 L0 24 Q22 22 24 0 L932 0','d1a569',1.6,.88);line('M9 257 L9 39 Q38 34 39 9 L305 9','f0ca82',1,.65)
            line('M74 0 C26 2 0 62 34 61 C70 60 41 16 26 49 M0 74 C2 26 62 0 61 34 C60 70 16 41 49 26','eac982',2)
            for i in [0,1]:
                if i:save(0,0,90,1,-1)
                draw('M18 96 Q9 48 42 21 Q20 49 29 64 Q25 60 22 59 Q19 90 18 96 M6 130 Q12 76 18 74 Q11 115 6 130','d8b274')
                gem(0,142,3.3,9,'e8c380');gem(0,161,2,4,'e4c489');gem(9,256,2,5,'cfaa65')
                if i:pop()
            star(12,12,16,'ffde95',1,45,1);star(12,12,8,'ffde95',1,0,1);pop()
    for x,y in [(960,29),(960,1051)]:decorate(x,y,378)

def button(x,y,id):medallion(x,y,33,'291c20');icon(x,y,id,33)
def sky(dark=.92):
    bg=ImageOps.mirror(Image.open(assets/'castle2.png'));bg=ImageEnhance.Contrast(bg).enhance(1.09);bg=ImageEnhance.Color(bg).enhance(1.23);image(bg,0,0,W,H)
    rect(0,0,1920,1080,grad((5,260),(1202,333),'0f101ffb','181429ec','1e172cce','1c122535','25121800',t=[0,.29,.55,.84,1]),a=dark)
    rect(0,0,1920,1080,grad((0,0),(0,1080),'0f0b20b8','0e0a1100','130c1600','1e0e1ad2',t=[0,.28,.66,1]))
    rect(0,0,1920,1080,rad(1050,510,1191,'140c1100','1309270a','0d071e88',t=[0,.58,1]))
    dust(300,(26,12,1880,555),['f3e5b7','68a5f8','edd9b1'],(.42,1.86),(.17,.8),.044)
    dust(224,(30,551,1914,1044),['f8dc7d','f58437','feac45'],(.75,2.25),(.23,.82),.068)

def fan(x,y,scale=1):
    save(x,y,0,scale);glow(0,0,558,'ed8133',.69,.75)
    for i,angle,dx,dy,w in [('M01',-22,-204,46,242),('I03',21,210,29,252),('P01',-4,-28,-14,294)]:
        save(dx,dy,angle);im=Image.open(next(samples.glob(i+'-*.png')));image(im,-w/2,-.75*w,w,shadow=13);pop()
    pop()

def motes(d,num=350,cl='ffba52',w=1.5):
    m=s.PathMeasure(path(d),False);line(d,cl,10,.4,8,plus);brush(d,'ffe39a',w,.87)
    for _ in range(num):
        q=R();v=U(-1,1);xy,t=m.getPosTan(m.getLength()*q);x=xy.x()+U(-8,8)+U(-31,31)*v;y=xy.y()+U(-7,7)+U(-39,39)*v
        if R()<.029:sparkle(x,y,U(3,14),'ffeaa5')
        else:circ(x,y,U(.34,2.4),ch(['fff4b7',cl,'ffdb70']),a=U(.3,.96))

def seal(x,y,r,c=G):
    save(x,y,0,r/100)
    for n in [74,79,98]:circ(0,0,n,None,c,1.5,.9)
    for i in range(48):
        save(0,0,i*7.5);stroke(0,-83,0,-95 if i%4==0 else -88,c,1.7);pop()
    for j in [1,-1]:
        save(0,0,0,j,1)
        draw('M0 65 Q22 44 31 44 Q56 22 57 -13 L57 -48 Q25 -38 0 -56Z','381d29',c,3)
        line('M0 54 Q49 28 49 2 L49 -37 Q21 -30 0 -47',c,1.4)
        draw('M0 29 Q20 15 36 21 L35 -14 Q15 -17 0 -7Z',c)
        line('M0 35 Q16 22 39 27 L39 -10','f8d786',2.6);stroke(0,0,0,28,'4f2218',2)
        pop()
    star(0,-30,30,'ffe8a3');star(0,-30,17,c,1,45,1);pop()

def home():
    init(119);sky();glow(1440,646,530,'fe7523',.29,.72)
    for i in range(4):
        x=U(1040,1650);y=U(380,458);glow(x,y,80,'ff9527',.23)
    x=476
    # instrument ring and the book club emblem
    for r in [319,325,341,413]:circ(x,453,r,None,'c49757',1.2,.26)
    for i in range(112):
        save(x,453,360*i/112);stroke(0,327,0,342 if i%7 else 352,'eac779',1.6,.41);pop()
    seal(x,204,86)
    for sign in [1,-1]:
        save(x,204,0,sign,1)
        line('M68 -6 Q122 -66 216 -44 Q144 -43 78 28 M85 5 Q145 -24 193 -25 Q128 -14 84 41 M82 21 Q125 0 166 -4 Q105 21 69 61',G,1.9)
        for i in range(7):
            xx=88+15*i;yy=-2-i*6.6;brush([(xx,yy),(xx+31,yy-14+i*1.35)],G,3.5)
        star(231,-46,10,L,1,0,1);pop()
    label(x,342,'霍格沃茨决斗俱乐部',33,'ffe5a7','serif',8,3,650)
    for i,a in enumerate('魔法布阵'):
        save(x+[-283,-95,93,278][i],[489,497,494,481][i],[-5,1,-3,4][i]);z=[190,164,164,191][i]
        label(0,7,a,z,'56261d','serif',0,4,900,2)
        label(0,0,a,z,['fff4c2','f7d38a','f1ba55','ffde91','d69241'],'serif',0,0,880,.4);pop()
    for xx,yy in [(114,476),(407,427),(630,550),(837,427)]:sparkle(xx,yy,17,'fff8c4')
    decorate(x,631,625)
    panel(x,747,456,110,'962f29');label(x,744,'开始决斗',48,'fff0be','serif',10,3,800);sparkle(x+171,693,15)
    for xx,nm,id in [(x-239,'卡牌图鉴','cards'),(x,'排行榜','cup'),(x+230,'玩法指南','book')]:
        medallion(xx,904,40,'3e2525');icon(xx,904,id,40);label(xx,975,nm,29,'ffebbe','serif',3,2,650)
    image('birdA-cut',909,84,310,229,1,9);glow(1016,268,112,'facc8e',.28)
    motes('M883 826 C927 639 1854 479 1769 775 Q1750 864 1610 870',437)
    fan(1392,737,1.07)
    motes('M915 712 C704 1087 1673 959 1772 762 Q1840 654 1735 631',520)
    motes('M928 760 C745 1073 1690 957 1785 733',223,w=.84)
    border();button(1684,106,'music');button(1780,106,'settings');savepage('01-主菜单')
if __name__=='__main__':home()

