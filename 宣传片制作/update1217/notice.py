"""A single scroll for the new rules and the complete twelve-creature bestiary."""
from keyart import *
from ui import font
import board,json
DATA={q["id"]:q for q in json.loads((R/"godot/data/cards.json").read_text("utf8"))}
W,H=1080,3960
C=W/2
INK='41231b'; RED='74242c';WARM='fff2d4';TEXT='faf3e5'

def txt(x,y,t,z=36,c=TEXT,align='c',k='sans',wt=700,space=.1,limit=990,sh=0):
    f=font(z,k,wt);l=sum(f.getlength(a)*.5 for a in t)+space*(len(t)-1)
    if l>limit:print('type fit:',t,round(l,2),limit,flush=True); z*=limit/l
    return label(x,y,t,z,c,k,space,sh,wt,0,align)

def rail(x,y,ln,sign,ink='e9c482',alpha=.92):
    save(x,y,0,sign,1)
    star(0,0,16,ink,alpha);star(0,0,8,'ffffe3',alpha,45,1)
    brush([(10,0),(ln,0)],ink,2.35,alpha,1,0);gem(28,0,6.5,3.7,ink,a=alpha)
    line('M6 0 Q28 -12 52 -8 M6 0 Q28 12 52 8',ink,1.27,alpha);pop()

def heading(y,t,sz=61):
    glow(C,y,430,'f5a442',.125,.22)
    width=lettering(C,y,t,sz,3.8,GOLD,860,3.3)
    for sign in (-1,1):
        half=width*.5+31;rail(C+sign*half,y,(W*.5-half-75),sign)

def ui_pic(key,x,y,w,angle=0,shadow=3,h=None):
    im=src(UI/(key+'.webp'));h=h or im.height*w/im.width
    save(x,y,angle);image(im,-w/2,-h/2,w,h,shadow=shadow,offset=(2,4));pop()

def sky():
    init(W,H,12172026)
    rect(0,0,W,H,grad((0,0),(0,H),'0a0a24','10162b','10102a','1e1029','0d172d','10202f','0e1128','09081a',t=[0,.22,.42,.55,.66,.75,.90,1]))
    image(cv.painted_sky(),0,0,W,488,.64)
    cv.castle('castle2',-421,53,1340,False,.24);cv.castle('castle2',408,45,1083,True,.23)
    rect(0,0,W,850,grad((0,0),(0,680),'090a1d8d','18173214','130e2360','080b22ef','0b102600',t=[0,.24,.48,.795,1]))
    glow(170,273,481,'ec6733',.51);glow(862,243,480,'4570d4',.54);glow(C,281,527,'278ef6',.3)
    glow(70,747,530,'1a508f',.29);glow(971,796,440,'794d99',.24)
    glow(C,1118,657,'ef9442',.23);glow(1052,1848,695,'79409e',.24)
    for x,y,r,col,alpha in [(85,2101,456,'9843fb',.3),(146,2317,424,'f83c59',.24),(100,2532,404,'43e69c',.2),(1127,2548,763,'1c87a0',.18),(0,3130,591,'33607d',.29),(1066,3460,585,'be7330',.22)]:
        glow(x,y,r,col,alpha,.82)
    for x,y,r,alpha in [(527,310,385,.58),(-31,828,440,.12),(1105,2070,373,.13),(-52,2667,378,.12),(1091,3270,388,.125),(429,4009,418,.13)]:
        astrolabe(x,y,r,alpha,-7)
    dust(1220,(0,0,W,H),['ffdfa2','ffe8ba','a3dcff','ffc876','ffffff'],(.23,1.66),(.18,.83),.04)
    for sx in (0,919):dust(392,(sx,1753,sx+161,H),['ffdfa2','ebbb8d','a3dcff'],(.4,2.12),(.18,.86),.055)
    glow(275,3854,798,'ed8b43',.13,.5);glow(997,3749,487,'4d80dd',.22,.8)

def hero():
    # The fan and brass title echo the main title reveal in the film.
    tail('M-43 395 C106 67 1007 -68 1075 342 Q1107 506 821 513',274,w=2.04,scatter=18,light=.97)
    for key,x,y,w,rot,side in [('C07',221,357,206,-26,-1),('S15',858,357,206,26,1),('S13',372,289,221,-13,-1),('C12',709,289,221,13,1),('S07',540,241,240,0,0)]:
        cv.foil_card(key,x,y,w,rot,side)
    glow(559,174,145,'61b3ff',.33,.56,plus);sparkle(561,182,25,'caefff')
    owl(173,135,180,6,'A')
    tail('M-39 226 C22 523 969 592 1092 220',322,w=2.5,scatter=24,light=.94)
    tail('M-22 307 C269 532 925 506 1141 243',195,w=1.4,scatter=19,light=.78)
    rect(0,252,W,617,grad((0,258),(0,614),'0e0b2700','0b0a21b7','0b0a21fc','0b0d2300',t=[0,.38,.67,1]))
    ell(540,386,484,112,'10081c',a=.93,bl=37)
    ell(540,380,207,71,'10081c',a=.88,bl=20)
    mark=src(A/'mark.png');mark=mark.crop((0,46,mark.width,475));image(mark,174,249,732,shadow=8,offset=(1,7))
    ribbon(C,503,694,101,'12 月 17 日更新公告',54,WINE,3.2)

def action_arrow(x,y):
    save(x,y)
    glow(0,-4,104,'ffbd4d',.21,.42)
    brush('M-62 10 Q-15 -20 54 -2','f5bc64',5.5,.98,.02,1)
    brush('M-44 12 Q-11 -10 43 -2','ffea9d',1.85,.95,.02,.98)
    draw('M32 -24 L66 0 L28 10 L42 -4 Z',grad((0,-18),(0,10),'ffffdc','f1ac39','ffe98f'))
    sparkle(-15,-6,9,'ffecbc');pop()

def reshuffle():
    heading(627,'弃牌洗回，继续抽牌',59)
    for x in [212,540,868]:glow(x,773,196,'cf9144',.26,.63)
    ui_pic('stock',210,773,213,-2,5)
    for i,deg in enumerate((-21,0,21)):
        ui_pic('back',540+42*(i-1),767+9*(i!=1),119,deg,3)
    sparkle(567,698,14,'fff6b5');sparkle(174,817,11,'ffe4a6')
    ui_pic('back',844,776,115,-11,4)
    save(877,767,9);image(card('S07').resize((292,438),Image.Resampling.LANCZOS),-59,-88.5,118,177,shadow=3);pop()
    flare(918,691,13)
    action_arrow(366,769);action_arrow(706,769)
    for x,t in [(210,'抽牌时牌库已空'),(540,'洗回己方全部弃牌'),(870,'继续这次抽牌')]:
        txt(x,900,t,37.5,WARM,'c','serif',790,.25,300,2)
    txt(C,978,'牌库和弃牌堆都空时，跳过这次抽牌，不扣血。',37,'cddff4')

def paper():
    top,bottom=1044,1784
    rect(48,top+8,1032,bottom+15,'080315',rr=14,a=.98,bl=24)
    w=1004;h=bottom-top
    pap=src(UI/'paper.webp');image(pap,38,top,w,h)
    rect(48,top+10,1032,bottom-10,None,'f8d191',1.9,rr=10,a=.86)
    for side in [-1,1]:rail(C+side*176,1129,205,side,'8d5024')
    txt(C,1129,'回合新规',54,RED,'c','serif',885,5)
    # Two-line explanations retain a readable size in a phone-width preview.
    body=[(1227,'抽牌','第 6 回合起，每回合抽 2 张','前 5 回合各抽 1 张。手牌上限 8 张，','满手时，新抽的牌直接进入弃牌堆。'),
          (1417,'魔力','剩余魔力可结转，上限 10 点','额外抽牌或生成卡牌时，每有 1 张加入','手牌，就恢复 1 点魔力。'),
          (1607,'枯竭','第 12 回合起，魔法枯竭','双方巫师每回合各失去 1 点生命。','第 16 回合起各失去 2 点，无视护盾和免疫。')]
    for i,(cy,kind,head,row1,row2) in enumerate(body):
        y=cy+24
        if i:
            y0=cy-72
            brush([(88,y0),(986,y0)],'905025',1.65,.8,.15,.15);gem(145,y0,9,4,'8b4c28')
        glow(155,y,115,'ffda7e',.22)
        if i==0:
            ui_pic('back',140,y+2,79,-14,3);ui_pic('back',170,y-5,79,12,3)
        elif i==1:
            save(153,y+1,-8,2.54);ell(1.2,3,14.2,22,'54231a',a=.36,bl=2.4);board.bottle(0,0,True);sparkle(6,10,2.7,'caffff');pop()
        else:ui_pic('hourglass',151,y,147,7,3)
        txt(248,cy-32,head,43,RED,'l','serif',880,.2,731)
        txt(248,cy+27,row1,35.5,INK,'l','sans',700,.1,729)
        txt(248,cy+76,row2,35.5,INK,'l','sans',700,.1,729)
    for x,y in [(67,1068),(1011,1750)]:sparkle(x,y,12,'fff7bc')

def cameo(x,y,r,im,color='f9c476',spell=False):
    save(x,y)
    circ(0,5,r+6,'080415',a=.87,bl=8)
    circ(0,0,r+7,'100a1d',grad((0,-r),(0,r),'fff4cb','a6703a','fbe39a','8f5520','ffe7a8'),2.4)
    circ(0,0,r+4,None,'b98b57',1.15)
    save();cl=s.Path();cl.addCircle(0,0,r);p.cv.clipPath(cl,doAntiAlias=True)
    image(im,-r,-r,r*2,r*2)
    circ(0,0,r,rad(0,-r*.1,r*1.12,'0c091200','0c091200','09051c55',t=[0,.68,1]))
    pop()
    circ(0,0,r+.05,None,grad((0,-r),(0,r),'fff8ce','e4aa54','be7833','ffc762'),2.4)
    if spell:
        for n in range(36):
            save(0,0,n*10);stroke(0,-r-10,0,-r-14 if n%3==0 else -r-12,color,1.57,.8);pop()
        for n in (-1,1):gem(n*(r+7),0,11,5.5,'ffd98e');sparkle(n*(r+7),0,10,'fff0c9')
    else:
        for n in (-1,1):gem(n*(r+6),0,7,4,'f6c581')
    sparkle(.648*r,-.81*r,10 if spell else 7,'fffdda');pop()

def spells():
    heading(1876,'三道新咒语',64)
    txt(C,1957,'每施放一道，己方巫师都会失去 1 点生命。',38,'ffdea4')
    entries=[('S13','夺魂咒',3,'目标下次会攻击同列的友军。','如果同列没有友军，就会攻击自己。','dbabff'),
             ('S14','钻心咒',4,'对目标造成 2 点伤害，','并让它跳过下一次攻击。','ffb4b1'),
             ('S15','阿瓦达索命',5,'击倒该列第一名敌方伙伴。','施放后，本回合不能再出牌。','98f5bf')]
    for i,(key,name,cost,one,two,color) in enumerate(entries):
        y=2105+211*i
        if i:
            z=y-107;brush([(80,z),(1006,z)],'eac48d',1.6,.51,.11,.03);gem(251,z,7,3,'ffd792',a=.76)
        im=src(A/f'ill-{key}.jpg').crop((37,13,503,479));im=ImageEnhance.Color(im).enhance(1.16)
        glow(156,y,204,color,.28,.94,plus);cameo(165,y,80,im,color,True)
        wl=txt(299,y-55,name,50,color,'l','serif',880,1.8,462,1.5)
        sep=299+wl+25
        gem(sep,y-54,4.6,6,'cba973');txt(sep+23,y-53,str(cost)+' 费',36,'ffe1a1','l','serif',810,1)
        txt(300,y+7,one,37,TEXT,'l',limit=690);txt(300,y+58,two,37,TEXT,'l',limit=690)

def creatures():
    heading(2713,'12 张神奇动物收入图鉴',58)
    txt(C,2792,'卢娜登场时，随机将一张 1 费神奇动物加入手牌。',37,'ffdfaa')
    for i in range(12):
        f=next((BEASTS/'无字插画').glob(f'C{i+1:02d}-*.png'));name=f.stem.split('-',1)[1]
        im=Image.open(f).convert('RGB');im=ImageEnhance.Color(im).enhance(1.08)
        center=[(.51,.38),(.5,.48),(.48,.37),(.5,.33),(.57,.33),(.46,.25),(.52,.47),(.48,.46),(.48,.3),(.49,.41),(.5,.37),(.5,.29)][i]
        k=[.82,.77,.84,.82,.86,.91,.89,.94,.91,.91,.94,.94][i];d=int(im.width*k)
        left=max(0,min(im.width-d,int(im.width*center[0]-d/2)));top=max(0,min(im.height-d,int(im.height*center[1]-d/2)))
        im=im.crop((left,top,left+d,top+d)).resize((318,318),Image.Resampling.LANCZOS)
        x=177+(i%4)*242;y=2926+(i//4)*226
        glow(x,y,147,'df9e43' if i<4 else '698bc3',.19,.92)
        cameo(x,y,73,im)
        unit=DATA[f'C{i+1:02d}'];assert unit['name']==name
        # Read the costs straight from the game. Embossed coin follows the artwork on each card.
        save(x-60,y+48)
        circ(0,2,27,'150d10',a=.76,bl=3)
        circ(0,0,25,grad((-14,-23),(17,25),'fff3c9','c07a32','f9ce73','875422'),'422215',1.9)
        circ(0,0,21,rad(-7,-11,39,'fffae1','ffcc70','b77831'),'855226',1.45)
        txt(0,-1,str(unit['cost']),33,'492410','c','serif',900)
        sparkle(-16,-18,6,'fffade');pop()
        txt(x,y+112,name,36,'fff0c7','c','serif',780,1,231,1.9)
    txt(C,3576,'这 12 张都是对局衍生物，不能收藏或加入卡组。',36,'d5e4f7')

def signoff():
    # A thin golden trail closes the full-length illustration without a box around the text.
    tail('M-69 3541 C-39 3667 191 3674 417 3655 Q982 3616 1141 3740',145,w=1.32,scatter=14,light=.65)
    tail('M-70 3740 C124 3595 749 3771 1147 3568',139,w=1.01,scatter=12,light=.58)
    heading(3728,'16 种特效可试放',57)
    for x,text in [(160,'玩法指南'),(391,'卡牌图鉴'),(688,'咒语或吼叫信'),(933,'试放')]:
        txt(x,3815,text,37,'fff5d7','c','serif',810,1)
    for x in [276,503,855]:
        save(x,3814);draw('M-16 -12 L10 0 L-16 12 L-7 0 Z','fbd282');pop()
    txt(C,3888,'不消耗卡牌，不计入战绩。',35,'d2e4ef')
    cv.edge()
    for x in (24,W-24):
        stroke(x,215,x,H-207,grad((0,199),(0,H-205),'e4ac5400','efca79aa','efca7988','efca7999','efca7900'),1.34)
        for y in [624,1024,1811,2674,3639]:
            gem(x,y,5.4,14,'f2d18a');star(x,y,15,'f2d18a')

def export():
    im=p.snap().convert('RGB').resize((1440,5280),Image.Resampling.LANCZOS)
    im=im.filter(ImageFilter.UnsharpMask(radius=1.03,percent=37,threshold=4))
    im.save(WORK/'notice.png',compress_level=2)
    jpeg(im,OUT/NEWS,3700000,96)
    for w,f in [(702,'notice-check'),(416,'notice-phone')]:
        h=round(w*H/W);im.resize((w,h),Image.Resampling.LANCZOS).save(WORK/(f+'.jpg'),quality=96,subsampling=0)
    for i in range(4):
        part=im.crop((0,i*1320,1440,(i+1)*1320)).resize((864,792),Image.Resampling.LANCZOS);part.save(WORK/f'scroll-{i}.jpg',quality=96,subsampling=0)

def build():
    for stage in [sky,hero,reshuffle,paper,spells,creatures,signoff,export]:
        print(stage.__name__,flush=True);stage()

if __name__=='__main__':build()
