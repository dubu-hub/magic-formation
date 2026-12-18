from board import *
from pathlib import Path

def heading(title,rhs):
    border();button(106,99,'arrow');label(166,99,'返回',30,'fbe3af',space=2,sh=2,align='l')
    label(960,100,title,59,L,space=10,sh=4,wt=860);decorate(640,101,251);decorate(1280,101,251);label(1755,99,rhs,28,'fae1ac',space=3,sh=2,align='r')

def leafsprig(x,y,tr,mirror):
    save(x,y,tr,mirror,1)
    brush('M0 0 Q103 -53 123 -164','f7cd77',3.3,.96,.8)
    for i in range(8):
        u=(i+.55)/8;xx=206*(1-u)*u+123*u*u;yy=-106*(1-u)*u-164*u*u;save(xx,yy,-37*u-17)
        for side in [-1,1]:
            save(0,0,(1-side)*39,1,1);draw('M0 0 Q-12 -22 3 -43 Q15 -21 0 0',grad((0,0),(0,-43),'bc6828','ffdf8b'),'f8d47f',.75);stroke(0,-2,3,-32,'844521',1.25,.78);pop()
        pop()
    pop()

def leaderboard():
    init(3318);sky(.89);rect(0,0,W,H,'170b1d83');heading('本地排行榜','个人战绩')
    trophy()
    ranking_table()

def trophy():
    glow(478,504,414,'ff8c1f',.48)
    for r in [291,307,312]:circ(485,530,r,None,G,1.3,.55)
    for i in range(100):
        save(485,530,i*3.6);stroke(0,-291,0,-311 if i%5==0 else -299,G,1.6,.65);pop()
    for i in range(9):
        save(485,530,i*40);line('M0 -259 Q70 -209 164 -199',G,1.17,.54);star(0,-259,9,L);pop()
    dust(216,(114,268,829,855),[G,L,'ffad4c'],(.5,2.1),(.12,.76),.08)
    for side in [-1,1]:leafsprig(485+side*72,766,side*4,side)
    cup=Image.open(assets/'cup-cut.png');cw=437*cup.width/cup.height;image(cup,485-cw/2,272,cw,437,shadow=17);sparkle(560,357,31);sparkle(380,653,13);motes('M229 517 C128 601 359 736 685 597 Q839 539 751 472',253)

def ranking_table():
    panel(485,789,444,91,'772323');label(485,784,'最佳战绩',40,L,space=6,sh=2,wt=830)
    label(485,897,'6 回合获胜   ·   剩余 18 生命',31,'f9e3b2',space=2,sh=2)
    parchment(871,208,870,756,1);panel(1306,213,416,84,'522428');label(1306,211,'决斗荣誉册',39,L,space=6,sh=2)
    xx=[987,1163,1392,1614]
    for x,t in zip(xx,['名次','获胜回合','剩余生命','施放咒语']):label(x,310,t,29,'764223',space=2,wt=780)
    stroke(934,349,1680,349,'945924',1.7);stroke(934,355,1680,355,'945924',1)
    for n,(turn,hits,cnt) in enumerate([(6,18,4),(7,16,6),(8,15,4),(8,13,5),(9,12,6)],1):
        y=407+(n-1)*96
        if n==1:rect(921,y-41,1691,y+41,grad((918,y),(1688,y),'a35c1d00','ba702144','e6ad434d','b97c2142','aa602000'),rr=6)
        if n<=3:
            col=['99522a','54505a','7c3d2c'][n-1];medallion(xx[0],y,28,col,border=2);label(xx[0],y,str(n),27,'fff3c7','black',sh=1)
        else:label(xx[0],y,str(n),28,'804524','black')
        for x,t in zip(xx[1:],[str(turn)+' 回合',str(hits)+' / 20',str(cnt)+' 次']):label(x,y,t,31,'76231a' if n==1 else INK,space=1,wt=840 if n==1 else 640)
        if n<5:stroke(950,y+48,1665,y+48,'9c6736',1.3,.59)
    decorate(1306,863,486,'975e2f');label(1306,906,'仅记录本机的获胜对局',24,'6f4528',space=2,wt=600)
    savepage('05-本地排行榜')

def manual():
    init(3219);desk();heading('玩法指南','霍格沃茨决斗俱乐部');pagebook(118,210,1684,749)
    for x,t in [(533,'战场与站位'),(1385,'回合流程')]:
        label(x,283,t,40,INK,space=5,wt=840)
        for side in [1,-1]:decorate(x+side*229,284,172,'9b612e')
    manual_diagram()
    manual_text()

def manual_diagram():
    # Miniature ink-and-watercolour deployment illustration.
    bx,by=283,363;bw,bh=530,337;cw=bw/3;rh=bh/4
    rect(bx-8,by-8,bx+bw+8,by+8+bh,'8d562b','6a3b1e',2.2,12)
    for j in range(4):
        for i in range(3):
            x=bx+i*cw;y=by+j*rh;c=['234351','365968','577374'] if j<2 else ['684333','9b5b3e','be895b'];rect(x,y,x+cw,y+rh,grad((x+10,y),(x+50,y+rh),*c),'513320',2,5);rect(x+5,y+5,x+cw-5,y+rh-5,None,'f9d79a',1,5,a=.48)
            if (i,j) not in [(1,0),(1,3),(0,1),(0,2)]:circ(x+cw/2,y+rh/2,12,None,'ffe6c1',1.3,.44);star(x+cw/2,y+rh/2,7,'ffe5b6',.72)
        label(218,y+rh/2,'前排' if 1<=j<=2 else '后排',24,'5d3b20',space=3,wt=720)
    stroke(bx-6,by+bh/2,bx+bw+6,by+bh/2,'ffedc9',3);glow(bx+bw/2,by+bh/2,284,'ffc666',.84,.045,plus)
    for i,desc in enumerate(['左列','中列','右列']):label(bx+(i+.5)*cw,333,desc,23,'795131',space=4)
    for i,j,fn in [(1,0,'enemy'),(1,3,'player'),(0,1,'professor'),(0,2,'P01')]:
        x=bx+cw*(i+.5);y=by+rh*(j+.5);token(x,y,fn,j>=2,[14,4,3,18][j],.43,j in [0,3])
    for j,t in enumerate(['敌方','我方']):
        panel(738,by+rh*(.5+3*j),105,47,'2a574d' if not j else '902d25',False);label(738,by+rh*(.5+3*j)-1,t,23,L,space=2,sh=2)

def manual_text():
    for i,t in enumerate(['双方各有三列，巫师位于后排中央。','前排单位优先迎战同列的对手。','敌方中列前排为空时，便可攻击巫师。']):label(527,764+i*54,t,28,INK,space=1,wt=650)
    for j,(title,desc,iconid) in enumerate([('抽牌与魔力','抽 1 张牌，魔力增加 1 点，上限为 10。','cards'),('部署与施法','选择卡牌和目标列，魔力足够即可继续出牌。','wand'),('结束回合','点击沙漏，结算同列对抗和延迟效果。','book'),('赢得决斗','先将对方巫师的生命值降至 0 即可获胜。','cup')]):
        y=386+128*j;medallion(1103,y+22,38,['653038','284250','2b5244','663225'][j],border=3);icon(1103,y+22,iconid,42);label(1173,y,title,33,'653118',space=3,align='l',wt=830);label(1173,y+50,desc,25,INK,k='sans',align='l')
        if j<3:stroke(1173,y+89,1709,y+89,'9b6538',1.2,.53)
    panel(1387,892,305,73,'7e2c22');label(1387,888,'开始决斗',31,L,space=4,sh=2,wt=800)
    savepage('06-玩法指南')

def preview():
    paths=sorted(DIR.glob('0?-*.png'));assert len(paths)==6
    b=Image.new('RGB',(2020,1713),'#22151a')
    for i,path in enumerate(paths):b.paste(Image.open(path).resize((976,549),Image.Resampling.LANCZOS),(24+(i%2)*996,24+(i//2)*563))
    b.save(DIR/'六个界面总览.jpg',quality=94,subsampling=0);b.resize((1380,1170),Image.Resampling.LANCZOS).save(DIR/'ui6.jpg',quality=92,subsampling=0)
if __name__=='__main__':
    leaderboard();manual();preview()

