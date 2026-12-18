from paint import *

def env():
    rect(0,0,800,875,grad((306,0),(400,867),'100f25','211839','5c2040','b34036','f99043','77222d','1a1027',t=[0,.16,.44,.56,.73,.79,1]))
    glow(588,518,377,'fd6222',.88)
    glow(601,577,182,'ffd560',.92)
    for i in range(205):
        x=U(-30,840);y=U(15,690);sc=U(20,245);a=U(.02,.21)
        c=ch(['251132','f76f4b','8c2441','24122f','fca764'])
        save(x,y,-8)
        ell(0,0,sc,sc*U(.015,.16),c,a=a,bl=U(2,11));pop()
    for i in range(4):
        c=['75233b','5a1c35','2d1230','210f24'][i];pts=[]
        for x in range(-15,834,16):
            y=647+i*48+sin(x/85+i*.66)*22+U(-7,7)-(x-390)**2*.00064
            pts.append((x,y))
        draw(pts+[(830,850),(-20,850)],c)
    def tower(x,y,w,h,c):
        save(x,y)
        rect(-w/2,0,w/2,h,c);rect(-w*.62,0,w*.62,.14*w,c)
        draw([(-w*.72,0),(-w*.5,-w*.38),(0,-w*1.9),(w*.55,-w*.29),(w*.72,0)],c)
        stroke(0,-w*2.3,0,-w*1.7,c,max(1,w/27))
        draw([(0,-w*2.22),(-w*.6,-w*2.34),(0,-w*1.99)],c)
        draw([(-w*.5,-w*.38),(-w*.42,-w*.3),(.1,-1.75*w)],'fc9041',a=.8)
        stroke(-w/2,.22*w,-w/2,h,'fe7b35',1.4,.57)
        for j in range(1,int(h/w)+1):
            for i in [-.28,-.10,.1,.28]:
                if R()<.7:rect(i*w-w*.03,j*w*.75,i*w+w*.035,j*w*.75+w*.18,'ffac54',a=U(.17,.92))
        pop()
    for i in range(11):
        x=U(502,809); y=U(541,681);tower(x,y,U(16,34),196,'561939')
    for x,y,w in [(650,562,55),(710,477,54),(741,515,29),(683,586,25),(675,535,18),(575,690,22),(767,590,52),(510,718,46),(171,655,44),(227,655,31),(105,566,42),(28,484,48)]:tower(x,y,w,298,'2a112c')
    draw('M-30 663 L158 720 280 800 507 789 615 711 745 659 811 610 814 900 -30 900Z','180e25')
    glow(657,636,165,'ff6140',.44,.33)
    # astronomical clock on the sky, with a recessed dial and radiating hours
    save(404,386,-14)
    for r,w,aa in [(310,1,.51),(339,4,.5),(346,1,.47),(382,2,.61),(399,2,.35),(403,6,.5),(431,1,.3),(470,4,.42)]:
        circ(0,0,r,None,'f9ae64',w,aa)
    for i in range(144):
        cv=None
        save(0,0,i*2.5);l=12 if i%12 else 27
        stroke(0,-344,0,-344+l,'f8ad55',1 if i%3 else 2,.58)
        if i%12==0: gem(0,-315,4,9,'ffcf85',a=.71)
        pop()
    nums=['XII','I','II','III','IV','V','VI','VII','VIII','IX','X','XI']
    face=s.Typeface.MakeFromFile('C:/Windows/Fonts/georgia.ttf');f=s.Font(face,36)
    from paint import cv
    for i,txt in enumerate(nums):
        save(0,0,i*30);cv.drawString(txt,-f.measureText(txt)*.5,-351,f,pa('f4a758',a=.76));pop()
    for i in range(6):
        save(0,0,ch([43,261,110,169])+U(-12,12))
        draw('M0 -415 L-10 -333 -3 -310 -3 90 3 90 3 -310 10 -333Z','fead49',a=.39);pop()
    pop()
    rect(0,0,800,900,rad(413,442,530,'49112a00','260b2700','130922c2',t=[0,.48,1]))
    dust(370,(34,30,766,780),['f6ce93','ffdc7b','f6efe8','f59769'],(.4,2.15),(.19,.96),.054)
    for i in range(3):
        save(390,448,[28,-16,-51][i]);ell(0,0,523,180+i*56,None,'fd9245',.81,.34);pop()

def brass(x1,y1,x2,y2):
    return grad((x1,y1),(x2,y2),'652c1b','b85920','f8a648','ffd992','883616','e38630','fff1bb','ab4b19','60201a',t=[0,.09,.19,.32,.48,.71,.79,.9,1])
def rivet(x,y,r):
    circ(x,y+2,r*1.13,'170b1a')
    circ(x,y,r,rad(x-.32*r,y-.46*r,r*1.38,'fffadb','ffa546','7a2313','ca7527'),'ffbe62',r*.09)
    circ(x-.34*r,y-.37*r,r*.14,'fffadd')

def chain(x,y,X,Y,bow):
    d=path(f'M{x} {y} Q{(x+X)/2+bow} {(y+Y)/2+65} {X} {Y}')
    m=s.PathMeasure(d,False);ln=m.getLength();n=int(ln/14)
    line(d,'441324',10,.59,4)
    for i in range(n+1):
        p,t=m.getPosTan(ln*(1-i/n));save(p.x(),p.y(),math.degrees(atan2(t.y(),t.x())))
        r=6.1 if i%2==0 else 2.5
        ell(0,0,10,r,None,'461522',6.7);ell(0,0,10,r,None,brass(-7,-5,8,5),4.5)
        brush('M-9 0 Q-6 -9 7 -4','fff1ad',1.6,.93)
        pop()

def ring(rx,ry,width,rune=False):
    c=brass(-rx,-ry*.89,rx,ry*.84)
    for i in range(8,0,-1):ell(-i*.34,i,rx,ry,None,'44121d' if i>5 else '7d2519',width+5)
    ell(0,0,rx,ry,None,'fff0b1',width+2.6)
    ell(0,0,rx,ry,None,c,width)
    ell(0,0,rx,ry,None,'a44618',width*.60,.71)
    ell(0,0,rx,ry,None,grad((0,-ry),(0,ry),'5d201a','c76925','6f291b','fdbd4c','6a271b'),width*.42)
    for k in [-1,1]:
        ell(0,0,rx+k*width*.32,ry+k*width*.34,None,'ffe5a1',1.2,.86)
    for i in range(120):
        a=i*pi/60;x=rx*cos(a);y=ry*sin(a);save(x,y,math.degrees(atan2(rx*sin(a),ry*cos(a))))
        if i%10==0:
            rivet(0,0,width*.28)
        elif i%5==0:gem(0,0,width*.18,width*.202,'fff1a9')
        elif rune:
            step=width*.235
            save(0,0,0,step/5)
            line(ch(['M-4 -3 L4 -3 -3 1 4 4','M-4 1 L2 -3 4 3 -4 1','M-4 -3 L4 0 -4 3 M1 0 L-2 -3','M-3 3 L3 -3 M-2 -3 L3 3','M-4 1 L4 1 M0 -3 L0 3','M-4 -3 L4 -3 -4 3 4 3']),'ffde89',1.29,.93);pop()
        else:stroke(-width*.18,0,width*.18,0,'ffe794',1,.71)
        pop()

def hourglass():
    save(0,0,-19)
    # the crisp faceted partial reflections on the hourglass
    shape='M-96 -120 C-104 -31 -12 -39 -10 -1 C-9 32 -102 42 -98 121 L98 121 C102 42 9 32 10 -1 C12 -39 104 -31 96 -120 Z'
    line(shape,'ff8b34',19,.69,27,plus)
    draw(shape,grad((-93,-20),(100,-11),'e0884e','feeeba55','b3492f75','3f153247','eb955e7e','72b0d94e','fcda85'),'ffca73',3)
    for i in [0,1]:
        save(0,0,180*i)
        draw('M-81 -113 Q-83 -64 -27 -38 Q-62 -72 -58 -113 Z','fee5a9',a=.68)
        brush('M82 -117 Q88 -82 52 -55','ffefe4',6,.94)
        brush('M-29 -111 Q-37 -91 -21 -67','fffadf',4,.67)
        brush('M65 -113 Q60 -71 37 -51','ffe6bf',2,.74)
        ell(0,-116,94,10,'f99d50','ffdd98',2,.44)
        pop()
    glow(0,7,146,'fa6f1f',.84,1.55,plus)
    for i in [0,1]:
        save(0,0,180*i)
        d='M-90 110 Q-58 96 -39 85 L0 62 Q30 80 53 95 L91 110 Q0 130 -90 110Z' if not i else 'M-81 71 C-70 79 -25 71 -5 53 Q16 71 80 69 L80 65 Q91 82 92 115 Q0 129 -91 115 Q-95 96 -81 71Z'
        draw(d,grad((0,65),(0,117),'ffffd3','ffd44e','ef6b0c','832714'),'fff09e',1.4)
        save();clip(d);dust(800,(-93,48,96,130),['fff8a1','ffdf68','f88026','fff3b5'],(.24,1.3),(.37,1),.001);pop();pop()
    for j in range(5):
        x=U(-4,5);d=f'M{x} 86 Q{U(-14,14)} 45 0 1 Q{U(-14,14)} -20 {x} -65'
        line(d,'ffcd48',11,.39,6,plus);brush(d,'fffed7',U(1.1,3),.78)
    for i in range(227):
        y=U(-67,77);x=U(-1,1)*(abs(y)/70)**1.45*44+U(-5,5)
        circ(x,y,U(.3,1.8),ch(['fff699','fffbde','ffdd64']),a=U(.52,1))
    for i in [0,1]:
        save(0,0,180*i)
        for x in [-112,112]:
            rect(x-6,-123,x+6,0,brass(x-6,0,x+6,0),'5e251c',1)
            stroke(x-3,-112,x-3,-7,'fff99e',1)
            for y in [69,103,112]:ell(x,-y,9.4,4,brass(x-9,0,x+9,0),'6b2713',1.1)
            rivet(x,-66,8)
        for y,w,h in [(-119,115,6),(-129,127,8),(-137,130,5),(-145,105,4)]:
            rect(-w,y-h,w,y+h,brass(-w,y,w,y),'6a2513',2,rr=5);stroke(-w+2,y-h,w-3,y-h,'ffdf89',1.7)
        for j in range(31):
            x=j*7.85-118;stroke(x,-132,x+1.5,-126,'622214',1.6,.71)
        draw('M-58 -146 Q-28 -148 -16 -166 L0 -177 12 -166 Q39 -142 70 -146 Z',brass(-60,-177,22,-137),'fee18d',1.2)
        rivet(0,-163,10);pop()
    for x in [-112,112]:rivet(x,0,12)
    glow(0,0,58,'ffe375',.92,1,plus);sparkle(0,0,29,'fffed5');sparkle(-77,-91,10,'fff9c1');pop()

def scene():
    env()
    chain(358,162,102,-55,-10);chain(357,162,813,-43,89)
    for x,y in [(275,124),(571,102),(687,54)]:sparkle(x,y,U(8,16),'ffedbb')
    glow(400,436,374,'ff521e',.55)
    save(405,446,-11)
    ell(0,0,225,225,rad(0,0,225,'bd400b77','4c0d1ec3','1c0929b6'))
    for x in [-1,1]:
        for y in [-1,1]:
            save(0,0,0,x,y)
            draw('M-55 -236 Q-14 -244 -13 -276 L14 -276 Q14 -246 44 -236 L10 -229Z',brass(-26,-266,16,-238),'ffd179',1)
            if y==1:
                ell(0,-289,18,26,None,'592119',12);ell(0,-289,18,26,None,brass(-18,-298,18,-273),8)
            pop()
    save(0,0,-36);ring(301,185,13);pop()
    ring(239,239,29,True)
    for i in range(4):
        save(0,0,90*i)
        for y,r in [(-268,16),(-256,19),(-246,18),(-235,14),(-226,11)]:
            rect(-r,y-5,r,y+5,brass(-r,0,r,0),'61261d',1.4,rr=3)
        rivet(0,-231,15);circ(0,-231,8,rad(-3,-234,12,'ffd675','bc3624','4f1125'),'65151a',1)
        pop()
    save(0,0,25);ring(205,180,16);pop()
    save(0,0,-19);ring(165,184,15);pop()
    hourglass()
    for x,y,r in [(0,-249,19),(-213,-107,20),(208,-116,11),(115,214,23),(-188,143,10),(43,-169,12),(-112,-86,13)]:sparkle(x,y,r,'fff0a1')
    pop()
    # helix of rising time-sand
    for j in range(8):
        k=U(-18,21);d=f'M160 {795+k} C{474+k} {711+k} {752+k} {415+k} {576+k} 516 C410 {582+k} {52+k} {648+k} 76 {496+k} Q95 355 200 330'
        brush(d,'ffa231',U(.5,2.2),U(.28,.88));line(d,'ff8133',6,.20,7,plus)
        m=s.PathMeasure(path(d),False)
        for i in range(107):
            xy,t=m.getPosTan(m.getLength()*R());x=xy.x()+U(-15,15);y=xy.y()+U(-16,16)
            if R()<.011: sparkle(x,y,U(5,14),'ffed88')
            else:circ(x,y,U(.3,2.3),ch(['fff598','ff9a26','fff7b4','fedd60']),a=U(.45,.93))
    dust(130,(53,60,755,793),['fcd290','ff6726','ffb35c'],(.4,1.7),(.36,.89),.065)

if __name__=='__main__':
    init(322);scene();im=finish(snap());im.save(root/'I03.png');proof(im.crop((0,0,W*S,854*S)),'hour')


