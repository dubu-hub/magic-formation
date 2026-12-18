from ui import *

def desk():
    image('desk2',0,0,W,H);rect(0,0,W,H,grad((20,0),(0,1080),'170e15d7','24121775','271119a5'))
    for i in [0,1]:
        save(0,0,180*i);pop()
    rect(0,0,W,H,rad(942,480,1180,'35202122','230f1400','0e0a1a9d'))
    glow(217,308,388,'f79022',.18)

def parchment(x,y,w,h,tag=0):
    save(x,y)
    rect(4,11,w+7,h+12,'180d13',rr=9,bl=13)
    for i in reversed(range(5)):
        rect(-3+i,-2+i,w+i,h+2*i,'bb834c','49281a',1.7,7)
    paper=grad((0,0),(w,14),'be8a53','dfbe84','f5e4bd','f6e4bc','e7c992','bb864a',t=[0,.09,.3,.62,.9,1]);rect(0,0,w,h,paper,'f1cd8d',2,5)
    save();clip([(0,0),(w,0),(w,h),(0,h)])
    if tag:
        art=Image.open(assets/'map.png');art=ImageOps.colorize(ImageOps.grayscale(art),'#743b14','#f7e3af');image(art,0,max(0,h-w*1.1),w,w*1.1,.42,blend=s.BlendMode.kMultiply)
    for j in range(int(w*h/190)):
        xx=U(1,w-1);yy=U(1,h-1);rr=U(.3,1.2);stroke(xx,yy,xx+U(-3.2,3.2),yy+U(-2,2),ch(['a46828','ffffff','b06e36']),rr,U(.1,.23))
    for i in range(118):
        xx=U(0,w);yy=U(0,h);ell(xx,yy,U(8,64),U(11,60),'995126' if i%2 else 'fdecb3',a=.053,bl=7)
    rect(0,0,w,h,grad((0,0),(0,h),'a05c2b64','b87b2e0d','4c290d00','6d36173e',t=[0,.14,.82,1]))
    pop();rect(11,11,w-11,h-11,None,'8f5429',1.55,3)
    for lr in (0,1):
        for tb in (0,1):
            save(11+lr*(w-22),11+tb*(h-22),0,1-2*lr,1-2*tb)
            line('M0 54 Q4 5 41 13 Q56 20 48 34 C43 46 24 33 37 25 Q41 24 42 27 M54 0 Q5 4 13 41 Q20 56 34 48 C46 43 33 24 25 37 Q24 41 27 42','956229',1.6)
            line('M0 104 L6 92 L6 20 Q20 20 20 6 L92 6 104 0','9a682e',1.4)
            star(12,12,8,'8f592e',1,45,1);pop()
    pop()

def pagebook(x,y,w,h):
    rect(x-20,y-2,x+w+25,y+h+40,'160810',rr=23,bl=24)
    rect(x-23,y-21,x+w+23,y+h+29,grad((x,y),(x+w,y+h),'973c24','381823','833624','431512'),G,3,22)
    for i in (0,1):
        save(x+i*w,y,0,1-i*2,1);parchment(0,0,w/2,h,1)
        for j in range(2):
            save(0,j*h,0,1,1-j*2);draw('M-25 86 L-25 -22 88 -22 Q17 1 -25 86',brass(-28,-28,43,35),'511e0e',2);line('M-19 55 L-19 -16 53 -16 Q11 -1 -19 55',L,1.5);rivet(-6,-4,8);pop()
        pop()
    xx=x+w/2;rect(xx-94,y,xx+94,y+h,grad((xx-94,0),(xx+94,0),'5a2a1700','72351948','3a1c12bc','381919cc','7235195f','632e1100',t=[0,.36,.48,.51,.61,1]))
    for yy in [72,124,h-120,h-72]:
        for side in (-1,1):circ(xx+side*22,y+yy,6.6,'4c2714','ad6732',2)
        d=f'M{xx-22} {yy+y} Q{xx} {yy+y-15} {xx+22} {yy+y}'
        line(d,'532911',7);line(d,'ddbb77',3)

def album():
    init(790);desk();border()
    button(106,99,'arrow');label(166,99,'返回',30,'fbe3af',space=2,sh=2,align='l')
    label(960,88,'卡牌图鉴',59,L,space=10,sh=4,wt=860)
    decorate(640,91,251);decorate(1280,91,251)
    label(1755,99,'共 48 张',29,'fae1ac',space=3,sh=2,align='r')
    for i,(name,col) in enumerate([('全部','88302b'),('伙伴卡','682325'),('咒语卡','243f59'),('魔药卡','275446'),('物品卡','502135')]):
        xx=960+(i-2)*273;yy=199+(0 if not i else 6);panel(xx,yy,250,100,col,False)
        label(xx,yy-13,name,33,L if not i else 'f2cea0',space=5,sh=2,wt=800)
        if i==0:star(xx-82,yy-12,9,L);star(xx+82,yy-12,9,L)
    pagebook(118,243,1684,733)
    for x,label1 in [(530,'伙伴与咒语'),(1390,'魔药与物品')]:
        label(x,298,label1,30,'704222',space=6,wt=700)
        for side in [1,-1]:decorate(x+side*210,298,180,'965f2e')
    for id,x in zip(['P01','S12','M01','I03'],[348,724,1196,1572]):
        image(Image.open(next(samples.glob(id+'-*.png'))),x-170,345,340,510,shadow=9,offset=(3,8))
    for j in [0,1]:
        xx=960+(j*2-1)*543;decorate(xx,912,406,'926333')
    panel(960,917,340,69,'4d2322',False);label(960,916,'01  /  12',30,'fbe3a7','en',2,1)
    for sd in [-1,1]:
        save(960+sd*116,916,0,-sd,1);icon(0,0,'back',31,'f9d895' if sd==1 else 'a88155');pop()
    savepage('03-卡牌图鉴')

def hp(x,y,n,ally):
    save(x,y);d='M0 -34 Q16 -22 35 -26 L34 4 Q33 26 0 42 Q-33 26 -34 4 L-35 -26 Q-16 -22 0 -34 Z'
    draw(d,'421725','361724',8);draw(d,grad((0,-32),(0,38),*(['b04225','721823','422028'] if ally else ['2c674f','18504a','122c30'])),brass(-36,-20,26,18),4);line(d,'ffe098',1.2)
    save(0,0,0,.865);line(d,'f9c678',1.5,.87);pop()
    if n is not None and n<20:
        line('M-35 -16 L-23 -8 -29 -1 -22 5 M-24 -9 L-16 -10','1c0c14',2.45)
        if n<16:line('M19 30 L14 16 21 12 20 7 M15 18 L9 14','230f18',3)
    if n is not None:label(0,1,str(n),29,'fff3cc','black',.5,1)
    pop()

def token(x,y,src,isfriend,hits,zoom=1,hero=False):
    save(x,y,0,zoom);color='932827' if isfriend else '154d51';light='ff9831' if isfriend else '75ecd9'
    glow(0,5,157,light,.72,.69);ell(3,62,107,17,'100817',a=.75,bl=6)
    for sd in [-1,1]:
        save(0,0,0,sd,1)
        d='M43 -13 C81 -1 105 -9 128 -37 Q117 19 77 21 L96 37 41 38 Z';draw(d,color,'35141a',5);line(d,'c88f48',2.6)
        for i in range(3):brush(f'M66 {7+9*i} Q103 {9+3*i} {116-6*i} {-16+12*i}','ffc977',2.6,.88)
        pop()
    medallion(0,0,80,color,'d49749',5);circ(0,0,70,None,'fcd47c',1.6)
    save();clip(s.Path.Circle(0,0,68))
    cut={'enemy':(150,0,407,255),'player':(195,8,480,293),'professor':(142,9,414,281),'P01':(183,0,630,447)}[src]
    im=Image.open(assets/(src+'.png') if src!='P01' else next((samples/'无字插画').glob('P01-*.png'))).crop(cut)
    image(im,-70,-70,140,140);pop();circ(0,0,68,None,light,2.1,.71)
    if hero:
        for i in [-1,1]:
            save(0,0,0,i,1);draw('M0 -81 Q41 -66 53 -78 Q37 -56 0 -67 Z',brass(0,-90,0,-67),'f6d487',1);pop()
        gem(0,-75,10,14,color,G,2);star(0,-75,6,L)
    if hits is not None:hp(84,39,hits,isfriend)
    pop()

def playmat(preview=True):
    x1,x2=405,1515;y1,y2=70,802
    rect(x1-25,y1-21,x2+25,y2+28,'100916',rr=40,bl=17)
    rect(x1-17,y1-17,x2+17,y2+20,brass(x1,y1,x2,y2),INK,3,30)
    rect(x1-11,y1-11,x2+11,y2+11,'352223',G,2.8,24)
    rect(x1-3,y1-3,x2+3,y2+3,'271721','b19561',1.7,23)
    save();clip(s.Path().addRoundRect(s.Rect.MakeLTRB(x1,y1,x2,y2),21,21))
    image('stones',x1,y1,x2-x1,y2-y1)
    rect(x1,y1,x2,y2,'191a26',a=.84)
    cut=Image.open(assets/'stone.png').crop((0,420,790,574)).convert('L')
    for j in range(4):
        for i in range(3):
            x=x1+i*370;y=y1+j*183
            cool=j<2
            rect(x,y,x+370,y+183,grad((x,y+20),(x+380,y+155),*(['172631','304451','2e535a'] if cool else ['80513a','604135','39272c'])),a=.93)
            stone=ImageOps.mirror(cut) if (i+j)%2==1 else cut
            if j%2==1:stone=ImageOps.flip(stone)
            stone=ImageOps.colorize(stone,('#111925' if cool else '#211822'),('#5c8791' if cool else '#c48f60'))
            image(stone,x,y,370,183,.54)
            for k in range(25):
                xx=U(x,x+370);yy=U(y,y+183);ell(xx,yy,U(17,68),U(6,23),ch(['d5cba7','352233','321522']),a=U(.022,.095),bl=5)
            for k in range(2):
                xx=x+U(30,320);yy=y+(0 if k==0 else 183);pts=[(xx,yy)]
                for t in range(6):
                    pts.append((pts[-1][0]+U(-14,14),pts[-1][1]+(1-k*2)*U(2,10)))
                line(pts,'181320',1.9,.45)
            rect(x+1.5,y+2,x+369,y+182,None,'1a1520',2.4,8,.59)
            rect(x+5,y+5,x+365,y+178,None,'d7bc91' if not cool else 'a3ced3',1.45,7,.34)
            for a in range(4):
                save(x+19+(a%2)*332,y+17+(a//2)*149,0,1-2*(a%2),1-2*(a//2));line('M0 22 L0 10 10 0 32 0','ebd7a1',1.5,.66);gem(1,1,3,3,'f3d9ac',a=.69);pop()
            if not preview or (i,j) not in [(1,0),(1,3),(0,1),(0,2)]:
                save(x+185,y+91)
                color='bec2b3' if cool else 'f7d8a6'
                for l in (28,34):circ(0,0,l,None,color,1.5,.39)
                for k in range(8):
                    save(0,0,45*k);gem(33,0,6,2,color,a=.51);pop()
                if not preview or (i,j)!=(1,2):line('M-13 0 L13 0 M0 -13 L0 13',color,3,.62)
                pop()
    glow(1169,395,560,'41b2c4',.43,.57);glow(569,459,515,'f49447',.52,.62)
    for x in [775,1145]:
        rect(x-4,y1,x+4,y2,grad((x-4,0),(x+4,0),'7c603e','331c1e','402324','dfc288'))
        for y in [70,253,436,619,802]:gem(x,y,9,16,'683d20',G,1.8);gem(x,y,4,8,G)
    for y in [105,410,593,746]:dust(62,(417,y,1495,y+70),['c6fbfb' if y<437 else 'ffe6a1','ffdeb0'],(.43,1.4),(.16,.76),.015)
    for q,c in [(-7,'77dfff'),(7,'ffb95b')]:stroke(x1,436+q,x2,436+q,c,7,.71,9)
    stroke(x1,436,x2,436,'ffedc0',2.4,.9);glow(960,436,552,'ffd977',.48,.08)
    pop()
    for x in [399,1521]:
        for y in [68,803]:rivet(x,y,12)
    for x in [590,960,1330]:
        gem(x,436,14,9,'703a1b',G,2);star(x,436,10,'fff0b8',1,90,1)
    if not preview:return
    target_effect(960,527)
    preview_tokens()

def target_effect(xx,yy):
    save(xx-960,yy-527);xx,yy=960,527
    rect(782,444,1138,611,None,'ffc454',7,8,.72,8);rect(785,446,1135,609,None,'ffde81',2.6,6)
    glow(xx,yy,158,'53c4ff',.88,.75)
    for i in (1,2):ell(xx,yy+22,92+i*12,32+i*5,None,'9befff',1.9,.82)
    for side in [1,-1]:
        save(xx,yy,0,side,1)
        for i in range(4):
            brush(f'M0 36 Q{122+8*i} 35 {108+5*i} -16','b8f5ff',1.8,.72)
        pop()
    star(xx,yy+3,39,'f2ffff');star(xx,yy+3,23,'ebffff',.94,45,1)
    for j in range(78):
        x=U(828,1083);y=U(452,598);circ(x,y,U(.5,2.4),'d6ffff',a=R())
    pop()

def preview_tokens():
    token(960,164,'enemy',False,14,.98,True);token(960,710,'player',True,18,.98,True)
    token(590,342,'professor',False,4,.86);token(590,526,'P01',True,3,.86)
    for y,t,bg in [(160,'对手','17403e'),(708,'我方','7c2827')]:panel(823,y,92,47,bg,False);label(823,y,t,21,L,space=3,sh=2)

def bottle(x,y,full):
    save(x,y);d='M-6 -19 L-6 -6 Q-21 7 -10 19 Q0 25 10 19 Q21 7 6 -6 L6 -19Z'
    draw(d,grad((-12,-15),(16,17),'fff2c7','3b3e4077','a9a69889','fff2b980'),'643f26',2)
    if full:
        glow(0,6,24,'3accff',.6);draw('M-10 2 Q-13 22 0 19 Q15 18 10 0 Q2 -2 -10 2Z',grad((0,0),(0,21),'76f0ff','008ca5','143768'),'09435b',1.2);ell(0,1,9.5,2,'a5ffff')
    brush('M-7 12 Q-12 5 -3 -5','fffef6',2.9,.95);rect(-7,-23,7,-14,brass(-8,0,8,0),'69411e',1,2);stroke(-8,-14,8,-14,'562f21',2.6);pop()

def envelope(x,y,z=1):
    save(x,y,-7,z);rect(-90,-53,90,58,'3a1a1b',rr=4,bl=7)
    rect(-92,-59,92,55,grad((-80,-48),(93,26),'cc9853','fff0b7','b97737'),'593220',2,3)
    draw('M-92 55 L-10 -18 10 -18 92 55Z',grad((-31,54),(7,-18),'e4be84','c38749'),'80552b',1.3)
    draw('M-92 -58 L-9 13 Q0 22 9 13 L92 -58Z',grad((0,-54),(0,15),'fce4b4','e7b66f'),'6a351c',2)
    line('M-80 -54 L0 9 80 -54','9f5b25',1.5);circ(0,3,24,rad(-9,-7,31,'de5f32','a3201b','6d141f'),'64201e',3);circ(0,3,18,None,'ee8957',2);star(0,3,15,'ffb376');star(0,3,10,'ea8b55',1,45,1);pop()

def battle():
    init(44);desk();border();playmat()
    button(109,101,'pause');label(171,100,'第 6 回合',32,L,sh=2,align='l')
    parchment(71,184,282,557,1);panel(212,202,251,59,'862b27',False);label(212,201,'我方行动',30,L,space=5,sh=2)
    image(Image.open(next(samples.glob('S12-*.png'))),100,260,224,336,shadow=8)
    decorate(212,624,207,'976231');label(212,664,'选中我方巫师',25,INK,space=1);label(212,699,'所在列的前排',25,INK,space=1)
    label(210,824,'魔力',27,'ffdc98',space=4,sh=2);label(210,883,'4 / 6',49,'fff2b5','black',2,3)
    for i in range(10):bottle(80+i*29,951,i<4)
    label(1634,99,'对手手牌',28,'ffe6a7',space=3,sh=2);button(1817,99,'settings')
    for i in range(4):
        save(1632+i*57,231+abs(i-1.5)*15,(-1.5+i)*11);rect(-56,-86,56,86,'2c1419',rr=9,bl=6);rect(-54,-87,54,76,grad((-50,-82),(50,70),'30665b','0e2e33','15222e'),G,3,8);rect(-48,-81,48,70,None,'cfa569',1.3,4);seal(0,-4,35)
        for side in [1,-1]:star(0,side*60,8,G)
        pop()
    decorate(1711,376,258);glow(1711,545,198,'ee8226',.47)
    # The brass hourglass is a physical end-turn control.
    save(1711,531,18,.76);hourglass();pop()
    panel(1711,715,249,73,'7e3520',False);label(1711,713,'结束回合',32,L,space=3,sh=2)
    envelope(1711,876,1.02);label(1711,981,'牌库  ·  16',28,'ffe3ad',space=2,sh=2)
    for key,dx,dy,a in [('P01',-319,936,-8),('M01',105,935,3),('I03',320,936,8),('S12',-133,912,-4)]:
        save(960+dx,dy,a);sel=key=='S12';ww=170 if sel else 150
        if sel:rect(-ww/2-3,-ww*.75-3,ww/2+3,ww*.75+3,'ffd974','ffcc4a',6,11,bl=8)
        image(Image.open(next(samples.glob(key+'-*.png'))),-ww/2,-ww*.75,ww,ww*1.5,shadow=7,offset=(1,6))
        if sel:rect(-ww/2-2,-ww*.75-2,ww/2+2,ww*.75+2,None,'ffde80',3,10)
        pop()
    savepage('02-决斗场')

def victory():
    init(105);sky(.65);rect(0,0,W,H,'18101b87');glow(638,535,564,'fa8b1b',.63);border()
    for i in range(72):
        save(599,504,360*i/72);brush([(0,-U(302,529)),(0,-65)],'f8c575',U(3,19),U(.04,.18));pop()
    for rr in (350,363,386,413):circ(591,505,rr,None,G,1.45,.46)
    dust(437,(135,141,1002,973),['ffd281','f5a525','ffefb0'],(.6,2.6),(.27,.96),.073)
    cup=Image.open(assets/'cup-cut.png');cw=618*cup.width/cup.height;image(cup,595-cw/2,179,cw,618,shadow=24);sparkle(638,298,44)
    motes('M151 521 C248 818 999 610 887 445',418)
    panel(593,824,603,130,'882b27');label(593,816,'决斗胜利',67,L,'serif',10,3,900)
    parchment(1090,147,620,736,1);panel(1400,168,380,84,'4e2525');label(1400,165,'决斗记录',38,L,space=7,sh=3)
    for i,(name,value) in enumerate([('决斗回合','9 回合'),('剩余生命','12 / 20'),('打出卡牌','14 张'),('施放咒语','6 次')]):
        yy=312+i*85;label(1179,yy,name,31,INK,space=2,align='l');label(1618,yy,value,32,INK,space=1,align='r',wt=800)
        if i!=3:stroke(1175,yy+43,1623,yy+43,'995429',1.3,.57)
    decorate(1400,634,456,'85502e');panel(1400,720,356,86,'802426');label(1400,718,'再来一局',37,L,space=4,sh=2);label(1400,816,'返回主菜单',28,INK,space=4)
    savepage('04-结算')
if __name__=='__main__':
    for key in (sys.argv[1:] or ['battle','album','victory']):globals()[key]()


