"""Game art, title lettering and the three schools of spell light."""
from pathlib import Path
import math,random,json,shutil
import numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageOps,ImageFilter,ImageEnhance,ImageChops,ImageColor
W=Path(__file__).resolve().parent
R=W.parent.parent
P=W.parent/'cut/public/update1217'
P.mkdir(exist_ok=True,parents=True)
F=Path('C:/Windows/Fonts');font=F/'Source Han Serif SC Heavy (TrueType).ttf'
index={}
# Game typography, cut as individual transparent layers, with an engraved champagne-gold edge.
def letter(key,txt,size,style='gold',tracking=4):
    k=2;sz=size*k
    face=ImageFont.truetype(str(F/'simkai.ttf' if style=='spell' else font),sz)
    aux=ImageFont.truetype(str(F/'NotoSerifSC-VF.ttf'),sz);aux.set_variation_by_axes([870])
    fonts=[aux if a in ' ·「」＋，？' else face for a in txt]
    adv=[(ft.getlength(a) if a!=' ' else sz*.23)+tracking*k for a,ft in zip(txt,fonts)]
    mask=Image.new('L',(round(sum(adv)+sz*2),int(sz*2.15)));d=ImageDraw.Draw(mask)
    x=sz
    for c,v,ft in zip(txt,adv,fonts):
        d.text((x,sz*1.56),c,font=ft,fill=255,anchor='ls',stroke_width=round(sz*.022) if style=='spell' else 0)
        x+=v
    mask=mask.crop(mask.getbbox()); w,h=mask.size
    margin=min(76,round(sz*.345)); mask=ImageOps.expand(mask,margin)
    out=Image.new('RGBA',mask.size)
    def plane(m,color,offset=0,amt=1):
        layer=Image.new('RGBA',m.size,color)
        layer.putalpha(m.point(lambda v:v*amt))
        out.alpha_composite(layer,(0,int(offset)))
    def ramp(colors,m):
        pos=np.array([float(x[0]) for x in colors]);cols=np.array([ImageColor.getrgb(x[1]) for x in colors]);Y=(np.arange(m.height)-margin)/h
        pix=np.asarray([np.interp(Y,pos,row) for row in cols.T]).T.astype('uint8')
        im=Image.fromarray(pix[:,None,:]).resize(mask.size);im.putalpha(m);out.alpha_composite(im)
    # A subtle amber inner bevel, a dark extruded edge and a restrained outer glow.
    border=mask.filter(ImageFilter.MaxFilter(2*max(2,int(sz*.012))+1))
    plane(border.filter(ImageFilter.GaussianBlur(sz*.072)),'#08020a',sz*.045,.98)
    plane(border.filter(ImageFilter.GaussianBlur(4)),'#0c0507',4,.98)
    if style in ['gold','spell','ice']:
        plane(border,'#3d170d' if style=='gold' else '#121430',sz*.027)
        plane(border,'#64361c' if style=='gold' else '#40243b',0)
        plane(mask,'#fffce4',-max(1,sz*.009))
        if style=='gold': ramp([(0,'#fff9cb'),(.23,'#ffe2a0'),(.5,'#ffedb0'),(.68,'#f6c36c'),(.89,'#d79143'),(1,'#ffe2a0')],mask)
        elif style=='spell': ramp([(0,'#fffde7'),(.45,'#ffffff'),(1,'#ffdd9b')],mask)
        else:ramp([(0,'#f5fbff'),(.5,'#e5ffff'),(1,'#7fcdfa')],mask)
    else:
        plane(border,'#110910',1,.86);plane(mask,'#ffe2a2' if style=='small' else '#fff7dd')
    out=out.resize((out.width//2,out.height//2),Image.Resampling.LANCZOS)
    out.save(P/(key+'.png'),optimize=True);index[key]=[out.width,out.height]

rows=[('r12','第 12 回合',46,'small',7),('thin','弃牌洗回，继续抽牌',66),('turn10','魔力上限固定为 10 点',51,'white',2),('cc','回合新规',55,'small',7),('plate','12 月 17 日更新',45,'small',8),('re','又抽到了！',76),('ready','咒语试放',61),('carry2','魔力留到下回合',81),('step5','先打出「神锋无影」',65),('gained','手牌 ＋1   魔力 ＋1',64),('foretell','牌库见底之后',76),('op','第 8 回合，连出三张',65),('ca','这一局，靠它翻盘',76),('new','神奇动物  ·  新咒语  ·  弃牌洗回',48,'small',4),
('round8','第 8 回合',46,'small',9),('empty','牌库见底',147,'gold',7),('comeback','还能翻盘吗？',87,'white',4),
('update','12 月 17 日  ·  版本更新',50,'small',6),('headline','弃牌洗回',116,'gold',8),('tag','最后一张牌，还能再打一次',58,'white',4),
('m1','第 1 回合',44,'small',7),('carry','剩余魔力带到下回合',78),('keep','先留住这 2 点',52,'white',3),('m2','第 2 回合',44,'small',7),('five','2 点结转 ＋ 3 点恢复',69),('total','现在有 5 点魔力',53,'white',3),
('luna','卢娜登场',81),('drawpet','随机获得一张 1 费神奇动物',53,'white',3),('bonus','每额外获得 1 张手牌，恢复 1 点魔力',60,'white',3),('pet','护树罗锅，跟上！',66),('petplus','与伙伴同列登场，生命 ＋1',50,'white',2),
('beasts','12 张神奇动物',86),('tokens','对局衍生物现已收入图鉴',49,'white',4),('book','卡牌图鉴',46,'small',7),('trial','16 种特效，随时试放',75),('free','不消耗卡牌，不计入战绩',49,'white',3),
('three','三道新咒语',92),('curse','每施放一次，己方巫师失去 1 点生命',54,'white',2),('s13','夺魂咒',98),('s14','钻心咒',98),('s15','阿瓦达索命',91),
('s13a','目标下次攻击同列友军',52,'white',2),('s13b','没有友军，就攻击自己',52,'white',2),('s14a','造成 2 点伤害',53,'white',2),('s14b','让目标跳过下次攻击',53,'white',2),('s15a','击倒同列一名敌方伙伴',52,'white',2),('s15b','本回合不能再出牌',53,'white',2),
('first','第 5 回合',43,'small',7),('blade','神锋无影',88),('early','前 5 回合，每回合抽 1 张',60,'white',2),('two','第 6 回合起，每回合抽 2 张',65),('limit','手牌上限 8 张，超出的牌进入弃牌堆',49,'white',2),('combo','魔力够，就能连续出牌',66),('used','咒语结算后，进入弃牌堆',61,'white',2),
('refill','牌库空了，就洗回弃牌',75),('drawagain','抽牌时，整叠弃牌洗回牌库',60,'white',2),('continue','这一抽，继续！',76),('log','点击信封，回看战况',61,'white',2),('nine','第 9 回合',44,'small',7),('returned','「除你武器」回到手里',62),
('fatigue','魔法枯竭',85),('fat12','第 12 回合起，双方巫师每回合各失 1 点生命',51,'white',2),('fat16','第 16 回合起，每回合各失 2 点',51,'white',2),('one','只剩 1 点生命',89),('again','这张牌，回来了',78),('last','神锋无影！',105,'ice',7),('win','1 点生命，翻盘！',81),('final','轮到你出牌了',67,'gold',10),('date','12 月 17 日  ·  弃牌洗回',45,'small',6),
('lumos','荧光闪烁',137,'spell',23),('glacius','冰冻咒',145,'spell',23),('echo','闪回咒',145,'spell',23),('fire','火焰熊熊',135,'spell',22)]

def geometry():
    # Original brass astrolabe: two fine planetary rings, engraved radial scales and glyphs.
    s=2400;c=s/2
    im=Image.new('RGBA',(s,s));d=ImageDraw.Draw(im)
    def at(a,r):return (c+math.cos(a)*r,c+math.sin(a)*r)
    def line(pts,w=3,alpha=180):d.line(pts,fill=(255,220,151,alpha),width=w,joint='curve')
    def dot(x,y,r,w=2,alpha=220):d.ellipse((x-r,y-r,x+r,y+r),outline=(255,228,165,alpha),width=w)
    for r,w,a in [(1132,2,175),(1119,2,145),(1100,5,250),(1034,2,255),(1022,2,235),(911,4,235),(901,2,156),(864,2,201),(729,3,185),(726,1,118),(625,2,120)]:dot(c,c,r,w,a)
    for j in range(360):
        ang=math.tau*j/360
        line([at(ang,1040),at(ang,1049+(44 if j%10==0 else 25 if j%5==0 else 7))],4 if j%5==0 else 2,235)
    for j in range(12):
        a=math.tau*j/12
        line([at(a,866),at(a+.52,865),at(a+math.pi*4/6,865)],2,156)
        line([at(a,1099),at(a+.042,1034),at(a,920),at(a-.042,1034),at(a,1099)],5,232)
        line([at(a,866),at(a+.024,827),at(a,690),at(a-.024,827),at(a,866)],4,245)
        dot(*at(a,1034),14,9);dot(*at(a,825),42,3)
        if j%3==0:line([at(a,624),at(a,1196)],3,225)
        for k in range(1,6):
            t=a+k*math.tau/72
            def glyph(x,y):return at(t+x*.001,966+y)
            v=22 if k%2 else -23
            line([glyph(0,-31),glyph(0,31)],4,218)
            line([glyph(-18,0),glyph(0,v),glyph(19,-v)],3,232)
            if (j+k)%3==0:dot(*glyph(0,v),11,3)
            else:line([glyph(-14,-v),glyph(0,0),glyph(18,6)],3,215)
    for i in range(6):
        a=math.tau*i/6;dot(*at(a,364),364,3,165)
    im=im.resize((1500,1500),Image.Resampling.LANCZOS);im.save(P/'seal.png')
    for key,color in [('blue',(120,212,255)),('violet',(201,150,255)),('gold',(255,196,88))]:
        g=Image.new('RGBA',im.size,color);g.putalpha(im.getchannel('A'));g.save(P/f'rune-{key}.webp',lossless=True)
    # Fine gold filigree, for headline brackets.
    ob=Image.new('RGBA',(530,78));d=ImageDraw.Draw(ob)
    for i in range(2):
        d.line([(0,39),(302,39+(1 if i else -1)*3),(480,39)],fill='#ffd786',width=2)
        d.line([(262,39),(385,39+(1 if i else -1)*9),(465,39)],fill='#fff1ae',width=2)
    d.polygon([(462,39),(490,24),(518,39),(490,54)],fill='#efae4b',outline='#fff6c7',width=2)
    d.polygon([(476,39),(490,6),(504,39),(490,72)],fill='#fff2be');ob.save(P/'flourish.png')
    # Designer-supplied card data is the authority, keep the two print revisions separate.
    for id in ['C%02d'%i for i in range(1,13)]+['P05','S07','S01','S11','S13','S14','S15']:
        src=R/f'godot/assets/cards/{id}.webp'
        if id.startswith('C'):src=next((R/'output/imagegen/04-神奇动物衍生池/卡牌').glob(id+'-*.png'))
        im=Image.open(src).convert('RGBA');im.thumbnail((760,1140),Image.Resampling.LANCZOS)
        im.save(P/f'{id}.webp',quality=97,method=4)
        if id.startswith('C'):im=Image.open(next((R/'output/imagegen/04-神奇动物衍生池/无字插画').glob(id+'-*.png'))).convert('RGB')
        else:im=im.crop((40,52,560,536)).convert('RGB')
        im.save(P/f'ill-{id}.jpg',quality=96,subsampling=0)
    for id in ['back','stock','mana1','hourglass','twinkle']:
        shutil.copy2(R/f'godot/assets/ui/{id}.webp',P/f'{id}.webp')
    for id in ['C07','C12','S13','S15','S07','C06']:
        im=Image.open(P/f'ill-{id}.jpg')
        im=ImageOps.fit(im,(1120,630)).filter(ImageFilter.GaussianBlur(22));im.save(P/f'mist-{id}.jpg',quality=95)
    # Split the original title from its club crest for a wide, readable lockup.
    orig=Image.open(P.parent/'art/logo.png');print(orig.size)
    orig.crop((0,496,orig.width,orig.height)).save(P/'mark.png')
if __name__=='__main__':
    for row in rows:letter(*row)
    (W.parent/'cut/src/update1217/titles.json').write_text(json.dumps(index,ensure_ascii=False,indent=2),encoding='utf8')
    geometry()
