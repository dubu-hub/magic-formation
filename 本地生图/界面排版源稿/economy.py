"""静态审稿图：加隆、对角巷和组牌。只取本地原画，不修改旧版界面。"""
from board import *
from hour import chain
import csv
import ui

DEST=PROJ/'output/imagegen/03-加隆与商店'
PREV=DEST/'预览'
ART=assets/'加隆'
CARDS=PROJ/'output/imagegen/02-全套卡牌'
NAMES=['07-主菜单与商店入口','08-首胜结算','09-每日任务','10-对角巷商店','11-高级邮包','12-收藏与组牌']
PREV.mkdir(exist_ok=True,parents=True)
with (CARDS/'卡牌索引.csv').open(encoding='utf-8-sig') as f:
    table={row['编号']:row for row in csv.DictReader(f)}
CREAM='ffedbc'; OX='79221f'; TEAL='194e47'; BROWN='704120'; GOLD=['fff7d3','ffdfa1','efb965','ffe29c']

def output(num):
    name=NAMES[num-7];im=snap().convert('RGB').resize((W,H),Image.Resampling.LANCZOS)
    a=np.asarray(im).astype('f');a+=(p.rand.normal(0,1.7,(H,W))+noise(W,H,2.6)*1.25)[:,:,None]
    im=Image.fromarray(np.uint8(np.clip(a,0,255)))
    im.save(DEST/(name+'.png'));im.resize((1360,765),Image.Resampling.LANCZOS).save(PREV/(name+'.jpg'),quality=95,subsampling=0)
    print(name,flush=True)

@lru_cache(maxsize=36)
def portrait(key,width=630,art=False):
    src=CARDS/'无字插画' if art else CARDS
    img=Image.open(src/table[key]['成图文件名']).convert('RGBA')
    if width<img.width:img=img.resize((width,round(img.height*width/img.width)),Image.Resampling.LANCZOS)
    return img

def playing(key,x,y,w,angle=0,shade=10):
    save(x,y,angle);image(portrait(key),-w/2,-w*.75,w,w*1.5,shadow=shade,offset=(2,10));pop()

def backplate(x,y,w,h,color='341a22',stroke_color='c99153',curve=12):
    save(x,y);a=w/2;b=h/2
    rect(-a,-b+6,a,b+7,'150a17',rr=curve,bl=9)
    rect(-a,-b,a,b,grad((0,-b),(0,b),mix(color,'e99957',.23),color,mix(color,'160e20',.45)),brass(-a,-b,a,b),4,curve)
    rect(-a+5,-b+5,a-5,b-5,None,stroke_color,1.35,curve*.74);pop()

def coin(x,y,r=32,shine=False):
    save(x,y,0,r/45);circ(1,6,46,'1d0c12',a=.81,bl=3)
    circ(0,3,45,brass(-43,-31,30,39),'602e16',2.4)
    circ(0,0,45,brass(-33,-36,32,35),'ffe0a3',1.9)
    circ(0,0,41.8,grad((-20,-38),(17,41),'9e421a','f7b455','b9631e','863b13'),'8c461a',1.4)
    for i in range(56):
        save(0,0,i*360/56);stroke(0,-37.7,0,-40.1,'ffe19b',1.8,.87);pop()
    circ(0,0,35.5,grad((-10,-35),(21,34),'ffedab','ffc76b','d68833','f2bf65'),'863f12',1.65)
    circ(0,0,33.3,None,'ffdf84',1.15)
    label(.3,2.5,'G',51,'fff1a2','en');label(0,.5,'G',51,['753513','9b501c','672b10'],'en')
    if shine:sparkle(-27,-32,18,'fffbd5');sparkle(29,24,7)
    pop()

def balance(amount,x=1713,y=103):
    backplate(x+11,y,213,64,'301724','b98341',31)
    coin(x-67,y-1,41,True);label(x+27,y-2,f'{amount:,}',38,CREAM,'en',1.4,2)
    gem(x+90,y,4,7,'efbb63');star(x+90,y,10,'ffeaae')

def wing(x,y,side=1,l=210,col=G):
    save(x,y,0,side*l/210,1)
    brush('M0 0 L210 0',col,2,.96,.9);gem(11,0,6,5,col);gem(31,0,3.2,2.8,col)
    brush('M19 -4 Q48 -12 110 -5',col,1.5,.94);brush('M19 4 Q48 12 110 5',col,1.5,.94)
    star(73,0,7,col);gem(151,0,6,3,col);pop()

def heading(title,amount,back='返回',w=60,y=105):
    border();button(104,y,'arrow');label(164,y,back,30,'ffe8b3',space=2,sh=2,align='l')
    wide=label(960,y-2,title,w,GOLD,space=8,sh=4,wt=860)
    for side in (-1,1):wing(960+side*(wide*.5+29),y,side,218)
    balance(amount,y=y)

def action(x,y,w,h,title,c=OX,sz=33,spacing=3,trim=False):
    panel(x,y,w,h,c,trim);label(x,y-3,title,sz,CREAM,space=spacing,sh=2,wt=830)

def price(x,y,n,w=220,h=74,c=OX):
    panel(x,y,w,h,c,False); r=h*.316;coin(x-(35 if n>=100 else 25),y-3,r)
    label(x+32,y-2,str(n),int(h*.455),CREAM,'en',1.6,2)
    if w>=205:
        for sd in [1,-1]:gem(x+sd*(w/2-29),y,4.5,7.7,'ffdc8b')

def art(name):return Image.open(ART/(name+'.png')).convert('RGB')

def scene(name,top='110d21df',bottom='1f1118c8',alpha=.29):
    image(art(name),0,0,1920,1080)
    rect(0,0,W,H,grad((0,0),(0,1080),top,'120a1f'+format(round(alpha*255),'02x'),'210e1c4f',bottom,t=[0,.33,.57,1]))
    rect(0,0,W,H,rad(975,490,1160,'25113200','170d2100','11071ea7',t=[0,.52,1]))
    dust(193,(53,47,1858,1031),[G,L,'f4b467'],(.56,1.99),(.16,.78),.066)

def wax(x,y,r,royal=False):
    save(x,y,0,r/44);cols=['943718','f2942e','ffed9e','a3541c','d28531','ffe09d'] if royal else ['54131d','a61d1c','f67b43','771720','a31e1c','ff995d']
    low,med,hi,sha,tint,edge=cols
    q=[]
    for k in range(85):
        a=k*pi/42;rr=42+1.4*sin(a*7+.2)+1.95*sin(a*5+1.1)+.95*sin(a*11+.5)
        q.append((rr*cos(a),rr*sin(a)))
    save(1,5);draw(q,'2b0e1e','270e15',4,.83,3);pop();draw(q,grad((-24,-40),(16,44),hi,tint,med,low,med),low,2.9)
    circ(0,0,36,rad(-18,-31,68,hi,med,sha,tint),low,2.2);circ(0,0,31.5,None,edge,2.2,.92)
    circ(0,0,27.9,None,low,1.4,.96)
    for i in range(16):
        save(0,0,i*22.5);circ(0,-24,1.17,edge);pop()
    for dy,cl in [(1.6,low),(-.85,edge)]:
        star(0,dy,23,cl,1,0,.93);star(0,dy,17,cl,1,45,1);circ(0,dy,4.2,cl)
    brush('M-36 -9 Q-29 -39 -6 -38',edge,3.6,.8);brush('M31 21 Q21 39 5 38',edge,2.8,.74)
    pop()

def letter(x,y,w,royal=False,angle=0,opened=False,part='all'):
    # A folded, gilt edged envelope and a hand-stamped eight-point sealing wax imprint.
    save(x,y,angle,w/320);outline='41212a' if royal else '642d16';ink='ffd482' if royal else 'ac6932'
    paper=['161932','353360','272744','16172a','51426b'] if royal else ['c58342','ffefba','e4b271','a66334','ecb872']
    shade,high,mid,deep,med=paper
    if part in ('all','back'):
        rect(-161,-92,161,107,'280d18',rr=8,bl=9,a=.74)
        if opened:
            flap='M-159 -93 L-16 -201 Q0 -212 16 -201 L159 -93 156 64 -154 64Z'
            draw(flap,grad((0,-208),(0,7),high,shade,deep),outline,5);line(flap,ink,2)
            for z in (0,9): line(f'M-150 {-92+z} L0 {-196+z} 150 {-92+z}',ink,1.9,.93)
        rect(-160,-98,160,99,grad((-131,-94),(147,76),shade,high,mid,deep),outline,3.6,3)
        if opened:
            rect(-157,-96,157,89,grad((0,-97),(0,56),'d69256','8e3e22','461d21'),rr=3)
            glow(0,-92,230,'ffd677',1,.48,plus)
    if part in ('all','front'):
        for sd in (-1,1):
            save(0,0,0,sd,1)
            d='M0 12 L160 -98 160 99 -4 91Z'
            draw(d,grad((0,33),(160,-5),deep,mid,high,shade),outline,3)
            line('M21 7 L151 -81 151 87',ink,2)
            line('M45 -7 L157 -87',ink,1.5)
            for xx,yy in [(133,-27),(144,23),(74,-12)]:star(xx,yy,U(4,9),ink,.8)
            pop()
        d='M-160 98 L-14 -19 Q0 -28 14 -19 L160 98Z'
        draw(d,grad((-138,99),(19,-53),shade,mid,high,mid),outline,3);line('M-137 90 L0 -19 137 90 Z',ink,2.15)
        if not opened:
            line('M-156 -92 L-10 29 Q0 36 10 29 L156 -92','25111b',8,.58,4)
            draw('M-160 -98 L-12 22 Q0 33 12 22 L160 -98Z',grad((0,-98),(0,20),high,mid,med,shade),outline,3.3)
            line('M-140 -91 L0 20 140 -91 Z',ink,2.5);line('M-117 -84 L0 10 117 -84 Z',ink,1.3)
            if royal:
                for xx in range(-105,106,21):
                    star(xx,-71,4.2,ink,.92)
                for rr in (12,19,24,29):circ(0,-46,rr,None,ink,1,.68)
                star(0,-46,23,ink);star(0,-46,17,ink,.8,45,1)
        for sd in (-1,1):
            save(0,0,0,sd,1)
            for b in [-1,1]:
                save(0,0,0,1,b)
                if b==-1 and opened:pop();continue
                draw('M160 99 L101 99 Q151 89 160 42Z',brass(110,70,161,100),outline,1.7)
                brush('M148 88 Q137 95 125 94',L,1.5);rivet(153,92,3.4);pop()
            line('M22 71 Q90 74 73 55 Q65 48 60 57 C58 66 78 72 102 78 M36 80 L116 80',ink,1.5)
            gem(31,70,4.6,4.6,ink);pop()
        if royal:
            for side in (-1,1):
                save(0,0,0,side,1)
                draw('M6 8 L34 5 50 67 29 55 16 74Z',grad((18,16),(38,66),'b33736','6a1627','a0312d'),outline,2);line('M30 19 L42 57 28 48 20 61 13 29','ffc876',1.65);pop()
        wax(0,6,44 if royal else 40,royal)
        if royal:sparkle(-24,-22,15)
    pop()

def mail_art(x,y,royal):
    save(x,y,-8 if not royal else 8,.72)
    glow(0,-15,240,'f5a443' if not royal else 'ffe27d',.81,.82)
    count=5 if royal else 3
    for i in range(count):
        u=i-(count-1)/2;ang=u*(13 if royal else 21)
        save(u*(41 if royal else 59),-64+abs(u)*10,ang)
        rect(-57,-81,57,80,'2c1821',rr=7,bl=5)
        rect(-54,-81,54,78,grad((-53,-82),(46,76),*(['6e2c39','2d1630','9a4637'] if royal else ['2b635b','0e2c35','213146'])),brass(-49,-79,55,78),4,6)
        rect(-47,-73,47,70,None,'e8b964',1.65,3);star(0,-56,10,L);seal(0,-8,34);pop()
    letter(0,11,320,royal)
    if royal:
        for xx,yy,rr in [(-155,-114,25),(-188,5,14),(130,-116,15),(154,60,24),(-56,99,11)]:sparkle(xx,yy,rr,'ffdf81')
    pop()

def shelf(x,y,w):
    save(x,y);a=w/2
    rect(-a,-9,a,42,'100618',rr=4,bl=11)
    rect(-a,-6,a,37,grad((0,-5),(0,36),'5a2415','a0542a','381b17','63301b','220f14'),'38161b',2,5)
    draw([(-a,-2),(-a+34,-35),(a-34,-35),(a,-2),(-a,-2)],grad((0,-34),(0,0),'321820','8f4d26','cc7c3b'),'572719',2)
    for i in range(143):
        xx=U(-a+26,a-90);yy=U(-22,29);brush([(xx,yy),(min(xx+U(42,461),a-10),yy+U(-2,.5))],ch(['270f0e','fbad5c','301515']),U(.7,2.7),U(.17,.62))
    for yy in [-1,5,25,31]:stroke(-a+3,yy,a-3,yy,'f0bd7a' if yy in [-1,25] else '341119',1.8,.93)
    for sd in (-1,1):
        save(0,0,0,sd,1);rect(a-59,-2,a+3,35,brass(a-54,-8,a+6,39),B,2,4);rivet(a-25,16,8);pop()
    pop()

def shop():
    init(34101);scene('alley1',top='100c21bd',bottom='1d0b15ff',alpha=.07)
    rect(36,143,1879,1047,grad((0,175),(0,1029),'160e1c00','1b0c1724','1a0a17b4','1f0f18e3',t=[0,.26,.6,1]))
    glow(251,471,510,'f68b25',.33);glow(1158,432,425,'ffb245',.25)
    heading('对角巷商店',370)
    # Cards stand on a wooden display ledge. The postal catalogue is a separate page.
    xx=642
    for sd in (-1,1):wing(xx+sd*120,241,sd,240)
    label(xx,240,'今日单卡',43,CREAM,space=6,sh=3,wt=850)
    shelf(xx,748,1060)
    for i,key in enumerate(['S12','P11','I06']):
        x=xx+(i-1)*342;w=280;y=532
        glow(x,600,299,'ff9f24',.44,.85)
        ell(x,741,153,14,'170c14',a=.91,bl=6)
        if key in ('P11','I06'):
            glow(x,528,330,'e6962d',.64,1.14);dust(79,(x-174,298,x+171,748),[L,G,'fc9d1c'],(.72,2.35),(.45,.97),.15)
        playing(key,x,y,w)
        if key in ('P11','I06'):
            save(x+86,316)
            d='M-32 -5 L32 -5 32 99 0 81 -32 99Z';draw(d,'32111b','39141b',6,bl=3)
            draw(d,grad((-32,0),(31,0),'641421','a63220','83202a','55111c'),brass(-28,0,25,73),3.7)
            line('M-25 0 L-25 87 0 73 25 87 25 0','ffda83',1.2)
            label(0,19,'传',25,L,sh=2);label(0,49,'说',25,L,sh=2);pop()
            sparkle(x-w/2+11,347,22);sparkle(x+w/2-7,710,28)
        price(x,844,[80,300,300][i],222,77,'852724')
    label(xx,943,'每日 00:00 更新 3 张 · 1–4 费 20/40/60/80 G · 普通 5 费 120 G',23,'f3cf97',space=2,sh=1,wt=650)
    label(xx,978,'P11 邓布利多 / I06 老魔杖：传说 300 G',22,'f3cf97',space=1,sh=1,wt=650)
    page=1233;yy=222;pw=563;ph=728;cx=page+pw/2
    backplate(cx,yy+ph*.5+2,pw+26,ph+27,'572122','e4aa59',14);folio(page,yy,pw,ph)
    action(cx,yy+12,412,82,'猫头鹰邮局','532336',36,5,True)
    for i,(nm,g,desc) in enumerate([('普通邮包',100,['随机获得 3 张卡牌']),('高级邮包',250,['随机获得 5 张卡牌','至少 1 张不低于 4 费'])]):
        y=421+i*284;tx=1636
        mail_art(1378,y+17,i==1)
        label(tx,y-82,nm,37,'572619',space=4,wt=870)
        for j,t in enumerate(desc):label(tx,y-21+38*j,t,23 if j else 24,'542d18',k='sans',space=.4)
        price(tx,y+(77 if i==0 else 89),g,190,66,'244f49' if not i else '663049')
    decorate(cx,553,454,'8e5427');stroke(page+39,862,page+pw-39,862,'90612f',1,.86)
    label(cx,897,'收藏同名最多 2 张；超出自动分解为加隆',23,'653a1e',wt=670)
    output(10)



def folio(x,y,w,h,strength=.25):
    parchment(x,y,w,h,0)
    im=ImageOps.fit(artwork_map(),(round(w-8),round(h-10)),centering=(.49,.41))
    image(im,x+4,y+5,w-8,h-10,strength,blend=s.BlendMode.kMultiply)

def artwork_map():return ImageOps.colorize(Image.open(assets/'map.png').convert('L'),'#7c441d','#ffefc8')

def orbit(x,y,r,color=G,alpha=.67,steps=108):
    save(x,y,0,r/350)
    for rr in [302,313,339,350]:circ(0,0,rr,None,color,1.3,.71*alpha)
    for i in range(steps):
        save(0,0,i*360/steps);stroke(0,-323,0,-344 if i%3==0 else -335,color,1.55,alpha)
        if i%(steps//12)==0:gem(0,-350,4.1,10,color,a=alpha);star(0,-303,12,color,alpha)
        pop()
    pop()

# The centrepiece of the five-card fan is a 5-cost card, not a guaranteed legendary.
DRAW=[('I02',322,479,246,-12,'收藏 ×2','20554d'),('S04',636,420,260,-6,'新卡','852a24'),
      ('I06',960,390,280,0,'传说','84471d'),('S12',1284,420,260,6,'新卡','852a24'),
      ('M01',1598,479,246,12,'分解 +10 G','583046')]

def opening_sky(show_heading=True):
    scene('alley0','0f1126b9','100e22fc',.66)
    rect(0,0,W,H,rad(919,586,1140,'50233c51','24103887','100923ae'))
    glow(960,662,870,'ae591d',.73,.86)
    orbit(960,601,432,'fece7c',.54,120)
    for i in range(81):
        save(960,656,U(-73,73));brush([(0,-U(360,699)),(0,-28)],ch(['ffd492','ffa33e','ff9d27']),U(4,23),U(.029,.17));pop()
    dust(460,(82,60,1840,1008),['ffd77a','ffa435','eadeac','f9bf67'],(.57,2.32),(.24,.92),.063)
    if show_heading:heading('高级邮包',130,'返回商店',57,102)

def light_streams():
    glow(960,710,570,'ffaf1e',.94,.42,plus);glow(960,712,212,'ffe092',.85,.56,plus)
    for sd in (-1,1):
        save(960,705,0,sd,1)
        motes('M-60 21 C169 144 903 144 857 -192 Q821 -363 384 -296',390,'ffae28',2.5)
        motes('M-40 13 C236 123 702 177 834 -76',160,'ed8d20',1.3)
        for n in range(21):
            x=U(90,768);y=U(-220,-38)
            brush(f'M{U(-120,109)} 30 Q{x*.88} -20 {x} {y}',ch(['ffdf66','ffe88f','fc951e']),U(.9,3.8),U(.24,.8))
        pop()

def reveal_card(row,badge=True):
    key,x,y,w,angle,txt,cl=row;save(x,y,angle)
    if key=='I06':
        glow(0,0,311,'ff9f08',.91,1.1,plus);rect(-w/2-4,-w*.75-5,w/2+4,w*.75+5,'fff199',rr=18,bl=10)
    playing(key,0,0,w,0,12)
    if key=='I06':
        rect(-w/2-2,-w*.75-2,w/2+2,w*.75+2,None,'fff1a3',3.6,15)
        for xx,yy,sz in [(-127,-199,26),(137,-69,14),(131,185,25),(-138,118,11)]:sparkle(xx,yy,sz,'fff9b1')
    if badge:
        by=w*.75+19;bw=170 if key in ('I02','M01') else 141
        panel(0,by,bw,53,cl,False);label(0,by-2,txt,24,CREAM,space=1.5 if key!='I06' else 4,sh=1,wt=820)
        if key=='I06':
            for sd in (-1,1):star(sd*47,by-2,10,L)
    pop()

def burst():
    for i in range(120):
        a=U(-1.42,1.42);r=U(41,363);x=960+sin(a)*r;y=722-cos(a)*r*.31
        if i%16==0:sparkle(x,y,U(6,16),'fffaae')
        else:circ(x,y,U(.49,2.38),ch(['fff7bb','ffd37f','ffbc4b']),a=U(.45,.96))
    for x,y,rr in [(748,751,15),(1128,707,16),(1002,701,22),(832,691,12),(945,683,10)]:sparkle(x,y,rr,'fff0ac')

def reward_button():action(960,970,322,74,'收入收藏','80241f',34,5,True)

def pack():
    init(7710);opening_sky();light_streams();letter(960,805,337,True,0,True,'back')
    glow(960,708,358,'ffae38',.79,.25,plus);burst()
    for i in (0,4,1,3,2):reveal_card(DRAW[i])
    letter(960,805,337,True,0,True,'front')
    # Lightweight repeat-card toast, shown alongside the duplicate card's dust refund.
    panel(1440,868,672,65,'23473f',False);coin(1162,868,21,True)
    label(1440,867,'重复卡已分解，获得 +10 加隆',22,CREAM,space=.8,sh=1,wt=780)
    reward_button();output(11)


def winged_mark(x,y):
    seal(x,y,86)
    for sign in [1,-1]:
        save(x,y,0,sign,1)
        line('M68 -6 Q122 -66 216 -44 Q144 -43 78 28 M85 5 Q145 -24 193 -25 Q128 -14 84 41 M82 21 Q125 0 166 -4 Q105 21 69 61',G,1.9)
        for i in range(7):
            xx=88+15*i;yy=-2-i*6.6;brush([(xx,yy),(xx+31,yy-14+i*1.35)],G,3.5)
        star(231,-46,10,L,1,0,1);pop()

def menu(background_only=False, split=None):
    init(119);sky();glow(1440,646,530,'fe7523',.29,.72)
    for i in range(4):glow(U(1040,1650),U(380,458),80,'ff9527',.23)
    if split:split("sky")
    x=490;orbit(x,449,352,'ddaf68',.39,120);circ(x,451,408,None,'e3bb71',1.25,.29)
    winged_mark(x,181)
    label(x,323,'霍格沃茨决斗俱乐部',33,'ffe5a7','serif',8,3,650)
    for i,a in enumerate('魔法布阵'):
        save(x+[-283,-95,93,278][i],[471,479,476,463][i],[-5,1,-3,4][i]);z=[190,164,164,191][i]
        label(0,7,a,z,'56261d','serif',0,4,900,2)
        label(0,0,a,z,['fff4c2','f7d38a','f1ba55','ffde91','d69241'],'serif',0,0,880,.4);pop()
    for xx,yy in [(128,458),(421,409),(644,532),(851,409)]:sparkle(xx,yy,17,'fff8c4')
    decorate(x,610,625)
    if split:split("title")
    if not background_only:menu_buttons(x)
    menu_illustration()
    if background_only:return
    border();balance(200,1499,106);button(1684,106,'music');button(1780,106,'settings');output(7)

def menu_buttons(x):
    action(298,730,354,99,'开始决斗','972523',42,5,False);sparkle(412,681,19)
    action(684,730,354,99,'对角巷商店','204849',39,3,False)
    for j,(nm,ic) in enumerate([('收藏与组牌','cards'),('每日任务','letter'),('排行榜','cup'),('玩法指南','book')]):
        xx=x+(j-1.5)*199;medallion(xx,895,40,'3e2525')
        if ic=='letter':
            save(xx,895,-6);rect(-21,-14,21,14,None,L,2.3,2);line('M-20 -13 L0 2 20 -13 M-20 13 L-5 0 M20 13 L5 0',L,2.2);circ(0,1,4,L);pop()
        else:icon(xx,895,ic,40)
        label(xx,965,nm,28,'ffebbe','serif',2,2,680)

def menu_illustration():
    image('birdA-cut',922,84,310,229,1,9);glow(1029,268,112,'facc8e',.28)
    motes('M883 826 C927 639 1854 479 1769 775 Q1750 864 1610 870',437);fan(1392,737,1.07)
    motes('M915 712 C704 1087 1673 959 1772 762 Q1840 654 1735 631',520)
    motes('M928 760 C745 1073 1690 957 1785 733',223,w=.84)


def go_back(n):
    button(104,101,'arrow');label(167,100,'返回主菜单',30,CREAM,space=2,sh=2,align='l');balance(n)

def checkmark(x,y,r,c=TEAL):
    save(x,y,0,r/20);circ(0,0,19,None,c,2.4);line('M-10 0 L-3 7 11 -8',c,4);pop()

def settle():
    init(105);sky(.65);rect(0,0,W,H,'18101b87');glow(567,522,603,'fa8b1b',.69);border();go_back(340)
    prize()
    settlement_table()

def prize():
    x=548
    for i in range(73):
        save(x,504,360*i/73);brush([(0,-U(302,520)),(0,-65)],'f8c575',U(3,19),U(.04,.18));pop()
    orbit(x,490,392,'fcc35e',.68,120);circ(x,490,412,None,G,1.45,.4)
    dust(410,(120,102,955,973),['ffd281','f5a525','ffefb0'],(.6,2.6),(.27,.96),.072)
    cup=Image.open(assets/'cup-cut.png');cw=615*cup.width/cup.height;image(cup,x-cw/2,155,cw,615,shadow=24);sparkle(x+36,279,42)
    motes('M109 508 C205 802 940 590 852 429',384);motes('M270 628 Q625 726 837 486',169,'fab65a',.92)

def settlement_table():
    x=548
    action(x,794,580,126,'决斗胜利','862322',65,9,True)
    label(x,938,'9 回合获胜    ·    剩余生命 12 / 20',30,'f9e3b2',space=2,sh=2)
    x=1370;folio(x-366,225,732,690,.31);action(x,243,418,88,'决斗奖励','59232b',39,5,True)
    for i,(nm,val) in enumerate([('获胜奖励','+60'),('每日首胜','+80')]):
        y=368+i*105;medallion(1107,y,30,['58222d','1e4c48'][i]);icon(1107,y,'cup' if not i else 'wand',31)
        label(1170,y,nm,33,INK,space=3,align='l');coin(1525,y,23);label(1647,y,val,35,'5b2819','en',space=1,align='r')
        if not i:stroke(1084,421,1656,421,'9a612e',1.4,.56)
    decorate(x,548,618,'8c5123');label(1089,623,'本局共获',36,'752419',space=3,align='l',wt=870)
    coin(1453,624,36,True);label(1652,621,'+140',52,'86261b','en',space=2,align='r')
    rect(1101,695,1640,756,grad((1101,715),(1640,715),'a56a1c00','b57b314a','ba702744','bb721d00'),rr=9)
    checkmark(1175,724,19);label(1373,724,'2 项任务奖励可领取',28,TEAL,space=1,wt=800);save(1561,724,0,-1,1);icon(0,0,'arrow',29,TEAL);pop()
    label(x,769,'败北 +20 G  ·  胜利 +60 G',22,'603d25',space=2,wt=720)
    action(1214,824,270,79,'对角巷商店','254b47',31,2);action(1521,824,270,79,'再来一局',OX,32,3);output(8)


def arched_owl(x,y,scale):
    save(x,y,0,scale);d='M42 790 L42 284 C42 -85 596 -85 596 284 L596 790Z'
    draw(d,'240e1a','1b0a12',34,.96,20);draw(d,'392233',brass(21,62,574,740),25)
    save();clip(d);image(art('messenger2'),0,0,640,786);rect(0,0,640,792,grad((0,589),(0,796),'210b1a00','1e081996'));pop()
    line(d,'f1c570',2.7);line('M24 765 L24 285 C24 -111 614 -111 614 285 L614 765',G,1.7,.8)
    for sd in (-1,1):
        save(319,283,0,sd,1)
        for j in range(9):
            save(0,0,(j+1)*9);gem(0,-295,3.5,7.4,L);pop()
        pop()
    glow(510,654,132,'f8aa35',.61);sparkle(510,654,17);dust(76,(15,136,617,736),[G,L,'fff1b6'],(.58,2.3),(.39,.83),.12);pop()

def tasks():
    init(2891);scene('counter0','130d1ad4','1e0d18ec',.36);heading('每日任务',370)
    glow(430,566,500,'f28224',.49);arched_owl(152,176,.926)
    shelf(446,887,658);letter(383,803,267,False,-13);letter(521,815,282,False,8)
    label(448,978,'本地 00:00 刷新',27,'ffdf9c',space=4,sh=2)
    for sd in (-1,1):wing(448+sd*129,978,sd,111,'c78c54')
    x=1303
    backplate(x,585,964,762,'662126','e2ae64',20);folio(836,216,934,735,.27)
    action(x,231,449,91,'今日委托','582430',40,6,True)
    for i,(name,done,total,ic,col) in enumerate([('完成 1 场决斗',1,1,'cup','592328'),('累计打出 5 张卡牌',5,5,'cards','234350'),('完成 2 场决斗',1,2,'wand','274d40')]):
        yy=382+185*i;medallion(956,yy,48,col,'ddac65',4);icon(956,yy,ic,52)
        label(1043,yy-27,name,33,INK,space=2,align='l',wt=840)
        label(1044,yy+38,'进度',25,'754323',space=1,align='l',wt=680);label(1117,yy+38,f'{done} / {total}',26,'5c351d','en',space=1,align='l')
        stroke(1223,yy+22,1223,yy+55,'9b6433',1.6,.7);coin(1270,yy+37,22);label(1311,yy+36,'+30',29,'7d3b1d','en',space=1,align='l')
        if i==0:
            save(1584,yy,-7);ell(0,0,98,43,None,'316453',3.3,.95);ell(0,0,91,37,None,'316453',1.3,.98);label(0,0,'已领取',30,'245644',space=4,wt=860)
            for sd in (-1,1):star(sd*70,0,8,'30634d');pop() if False else None
            pop()
        elif i==1:action(1583,yy,204,74,'领取',OX,32,4)
        else:
            label(1584,yy,'进行中',29,'80512c',space=3,wt=710)
            for sd in (-1,1):gem(1584+sd*77,yy,5,4,'935725')
        if i<2:
            for sd in (-1,1):stroke(x+sd*14,yy+94,x+sd*399,yy+94,'8d5929',1.3,.67)
            star(x,yy+94,10,'905126',1,45,1)
    action(x,879,332,79,'前往决斗','244c43',33,5,True);output(9)


DECK=[
    'P01','P01','P02','P03','P04',
    'P05','S01','S01','S04','S06',
    'M01','M01','M05','I02','I02',
]

def deck():
    init(4806);scene('counter0','110c1abc','220d1dea',.39);heading('收藏与组牌',130,w=51)
    folio(54,203,643,687,.16);folio(714,203,1151,687,.12)
    action(377,226,376,75,'我的收藏','592632',34,5,True)
    label(377,300,'48 种魔法卡  ·  点击加入或替换',23,'644525',space=1,wt=700)
    for i,(text,col) in enumerate([('全部','762522'),('伙伴','683229'),('咒语','314d61'),('魔药','335847'),('物品','55394a')]):
        x=147+i*116;panel(x,349,107,43,col,False);label(x,348,text,20,'fff0c6',space=1,wt=700)
    for i,(key,x,total,col) in enumerate([('P01',192,1,'7b3027'),('S04',376,1,'305462'),('I02',560,2,'563d50')]):
        y=515;playing(key,x,y,176,[-5,0,5][i],7);glow(x+65,y-101,75,'e6a449',.21)
        panel(x,y+156,128,38,col,False);label(x,y+155,f'收藏  {total} / 2',19,CREAM,space=1,wt=730)
    label(376,788,'同名卡达到上限后不会重复入藏',21,'684629',space=1,wt=680)

    action(1289,228,530,79,'当前决斗卡组','592632',37,7,True)
    panel(1717,303,177,51,'244c43',False);label(1717,303,'15 / 15 张',21,CREAM,space=1,wt=800)
    collections={k:DECK.count(k) for k in set(DECK)}
    for i,key in enumerate(DECK):
        col=i%5;row=i//5;x=862+207*col;y=402+174*row
        w=124;playing(key,x,y,w,0,5)
        if collections[key]>1:
            panel(x+39,y-w*.75+14,40,29,'1f5045',False);label(x+39,y-w*.75+14,'×2',17,CREAM,space=.3,wt=830)
    action(1094,852,335,59,'卡组同名最多 2 张','314e43',22,2,True)
    action(1481,852,282,59,'保存卡组','812520',24,4,True)

    backplate(960,978,1816,116,'5a291d','dcad63',9)
    label(960,943,'收藏同名最多 2 张   ·   卡组固定 15 张，同名最多 2 张',22,CREAM,space=1,wt=790)
    label(255,984,'重复分解返还',22,'f7d798',space=1,wt=740)
    values=['1 费 · 5 G','2 费 · 10 G','3 费 · 15 G','4 费 · 25 G','普通 5 费 · 40 G','传说 5 费 · 100 G']
    for i,text in enumerate(values):
        xx=448+i*255
        if i:stroke(xx-114,970,xx-114,998,'dda865',1.15,.66)
        label(xx,984,text,19,CREAM,space=.3,wt=740)
    label(960,1021,'超出收藏上限立即自动分解；不升级、不闪卡、不增加额外战斗效果。',20,'f3d5a0',space=1,wt=690)
    output(12)


if __name__=='__main__':
    for item in (sys.argv[1:] or ['menu','settle','tasks','shop','pack','deck']):globals()[item]()
