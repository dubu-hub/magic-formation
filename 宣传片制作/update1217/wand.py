"""Animated wand calligraphy and airborne sparks. Screen the plate over the two edits."""
from pathlib import Path
import math, random, numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops, ImageOps
from concurrent.futures import ThreadPoolExecutor
P=Path(__file__).resolve().parent.parent/'cut/public/update1217/ink';P.mkdir(exist_ok=True)
W,H=1920,1080
pi=math.pi;sin=math.sin;cos=math.cos

def cap(n):return max(0,min(1,n))
def curve(r,x,a):
    if x==0:
        return (-122+2190*r,635-345*r+179*sin(2*pi*r+1.7)+a*sin(4*pi*r))
    if x==1:
        return (2020-2170*r,815-530*r-182*sin(2*pi*r+1.25)+a*sin(5*pi*r))
    theta=-pi*.73+r*2.52*pi
    k=(1+2.25*(abs(r-.51)**1.4))
    return (960+cos(theta)*(480+a)*k,540+sin(theta)*(245+a/2)*k-.27*(cos(theta)*590*k))

def build(params):
    kind,idx=params;t=idx/45
    rn=random.Random(2389+kind*44)
    ink=Image.new('L',(W,H));d=ImageDraw.Draw(ink)
    time=cap((t-.005)*1.55); time=time**1.4 if kind!=2 else time
    def dash(x,y,x2,y2,v,w):d.line((x,y,x2,y2),int(max(0,min(255,v))),max(1,round(w)))
    def star(x,y,r,v):
        d.polygon([(x,y-1.7*r),(x+r*.17,y-r*.13),(x+1.08*r,y),(x+.11*r,y+.16*r),(x,y+1.7*r),(x-r*.14,y+.13*r),(x-1.05*r,y),(x-.2*r,y-.2*r)],int(v))
    for n in range(530):
        g=rn.uniform(0,.96);age=time-g;v=rn.uniform(.55,1.15);a=rn.uniform(0,pi*2);decay=rn.uniform(.06,.46);q=rn.uniform(.4,2.6);k=rn.uniform(.05,1.2)
        if not 0<age<decay: continue
        r=age/decay; u=1-(1-r)**2
        x0,y0=curve(g,kind,0);x=x0+cos(a)*k*260*u;y=y0+sin(a)*k*218*u+r*r*59
        lum=240*(1-r)**.48*v
        if n%9==0:star(x,y,q*6*(1-r),min(255,lum*1.4))
        else:dash(x,y,x-cos(a)*q*4*(1-r),y-sin(a)*q*4*(1-r),lum,q)
    for strand in range(10):
        k=rn.uniform(-100,100) if strand<9 else 0
        last=None
        for j in range(351):
            r=time-(350-j)*.00152
            if r<0:continue
            u=(time-r)*1.87
            x,y=curve(r,kind,k*(.31+u));y+=k*math.sin(u*9+strand*1.93+r*1.8)*min(1,u*3)
            if last:dash(*last,x,y,255*(1-u)**.7*(1 if strand==9 else .26+.042*strand),(7 if strand==9 else 2.7)*(1-u))
            last=(x,y)
    a,b=curve(time,kind,0);star(a,b,58,255)
    d.ellipse([a-15,b-15,a+15,b+15],255)
    for i in range(3):dash(a-(270-i*65),b+i-1,a+(270-i*65),b+i-1,72+i*45,2)
    # Radial flare and expanding starburst at the scene change.
    u=cap((idx-21)/24);q=math.exp(-abs(idx-25)*.37)
    for n in range(270):
        ang=rn.uniform(0,2*pi);speed=rn.uniform(.22,1.22);r=(u**.74*1460+56)*speed
        x=960+cos(ang)*r;y=540+sin(ang)*r*.8
        if idx>21:
            l=rn.uniform(15,130)*(1-u)**1.9;dash(x,y,x+cos(ang)*l,y+sin(ang)*l*.8,220*(1-u)*rn.random(),rn.uniform(.4,3.4))
    if q>.08:
        d.ellipse((960-144*q,540-75*q,960+144*q,540+75*q),fill=255)
        star(960,540,q*241,255)
        dash(0,540,1920,540,205*q,4)
    small=ink.resize((480,270),Image.Resampling.BILINEAR)
    light=Image.new('L',ink.size)
    for m,sigma,strength in [(small,22,5.6),(small,6.2,3.9),(small,1.3,2.3),(ink,1.2,.66)]:
        b=m.filter(ImageFilter.GaussianBlur(sigma)).point(lambda x:x*strength)
        if b.size!=ink.size:b=b.resize(ink.size,Image.Resampling.BILINEAR)
        light=ImageChops.add(light,b)
    light=ImageChops.add(light,ink)
    pal=[[(0,0,0),(79,26,2),(249,126,12),(255,201,85),(255,251,218)],[(0,0,0),(1,34,77),(9,151,249),(121,228,255),(244,255,255)],[(0,0,0),(45,7,83),(164,63,249),(228,136,255),(255,241,255)]][kind]
    lut=[np.interp(np.arange(256),[0,22,99,179,255],rr).astype('uint8').tolist() for rr in zip(*pal)]
    bright=Image.merge('RGB',tuple(light.point(x) for x in lut))
    bright.save(P/f'{kind}-{idx}.webp',quality=92,method=2)
if __name__=='__main__':
    with ThreadPoolExecutor(5) as pool:list(pool.map(build,[(k,j) for k in range(3) for j in range(46)]))
    out=Image.new('RGB',(1440,810));
    for k in range(3):
        for i,n in enumerate([14,21,26]):out.paste(Image.open(P/f'{k}-{n}.webp').resize((480,270)),(i*480,k*270))
    out.save(Path(__file__).resolve().parent/'vfx.jpg',quality=96)
