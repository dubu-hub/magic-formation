import sys, os, re, math, random
from pathlib import Path
from math import sin,cos,pi,hypot,exp,atan2,sqrt,radians
from functools import lru_cache
import numpy as np
from PIL import Image,ImageDraw,ImageFont,ImageFilter,ImageChops,ImageEnhance
root=Path(__file__).parent
sys.path.insert(0,str(root/'lib'))
import skia as s
U=random.uniform
R=random.random
ch=random.choice
W,H=800,1200
S=int(os.getenv('SCALE','2'))
PROJ=root.parent.parent
rand=np.random.default_rng(500)

def init(seed=77):
    global cv,surf,rand
    rand=np.random.default_rng(seed)
    random.seed(seed)
    surf=s.Surface(S*W,S*H)
    cv=surf.getCanvas()
    cv.clear(0x00000000)
    cv.scale(S,S)

def snap():
    a=surf.makeImageSnapshot().toarray(colorType=s.ColorType.kRGBA_8888_ColorType,alphaType=s.AlphaType.kUnpremul_AlphaType)
    return Image.fromarray(a)

def insert(im):
    im=s.Image.fromarray(np.asarray(im.convert('RGBA')),colorType=s.ColorType.kRGBA_8888_ColorType,alphaType=s.AlphaType.kUnpremul_AlphaType)
    cv.drawImageRect(im,s.Rect.MakeWH(W,H))

def co(x):
    if type(x)==int:return x
    if not isinstance(x,str): return x
    if x[0]=='#': x=x[1:]
    if len(x)==3: x=''.join(a*2 for a in x)
    if len(x)==8:return int(x[-2:]+x[:6],16)
    return 0xff000000+int(x,16)

def grad(a,b,*cols,t=None):return s.GradientShader.MakeLinear([a,b],list(map(co,cols)),t)
def rad(x,y,r,*cols,t=None):return s.GradientShader.MakeRadial((x,y),r,list(map(co,cols)),t)
def mix(a,b,t):
    a,b=co(a),co(b)
    return ''.join('%02x'%int(((a>>i)&255)*(1-t)+((b>>i)&255)*t) for i in [16,8,0])
def pa(c,w=0,a=1,bl=0,blend=None):
    p=s.Paint(AntiAlias=True)
    if isinstance(c,s.Shader):p.setShader(c)
    else:p.setColor(co(c))
    if w:
        p.setStyle(s.Paint.kStroke_Style);p.setStrokeWidth(w);p.setStrokeCap(s.Paint.kRound_Cap);p.setStrokeJoin(s.Paint.kRound_Join)
    if a<1:p.setAlphaf(p.getAlphaf()*max(0,a))
    if bl:p.setMaskFilter(s.MaskFilter.MakeBlur(s.BlurStyle.kNormal_BlurStyle,bl))
    if blend:p.setBlendMode(blend)
    return p

def save(x=0,y=0,angle=0,sx=1,sy=None):
    cv.save(); cv.translate(x,y);cv.rotate(angle);cv.scale(sx,sx if sy==None else sy)
def pop():cv.restore()

def path(d):
    if isinstance(d,s.Path):return d
    p=s.Path()
    if not isinstance(d,str):p.addPoly(d,False);return p
    tokens=re.findall(r'[MLQCZ]|-?(?:\d+\.?\d*|\.\d+)',d)
    i=0; cmd='M'
    while i<len(tokens):
        if tokens[i].isalpha():cmd=tokens[i]; i+=1
        n={'M':2,'L':2,'Q':4,'C':6,'Z':0}[cmd]
        {'M':p.moveTo,'L':p.lineTo,'Q':p.quadTo,'C':p.cubicTo,'Z':p.close}[cmd](*map(float,tokens[i:i+n]));i+=n
        if cmd=='M':cmd='L'
    return p

def clip(d):cv.clipPath(path(d),doAntiAlias=True)
def draw(d,c=None,ink=None,w=1,a=1,bl=0,blend=None):
    p=path(d)
    if c is not None:cv.drawPath(p,pa(c,0,a,bl,blend))
    if ink is not None:cv.drawPath(p,pa(ink,w,a,bl,blend))
def line(d,c,w=1,a=1,bl=0,blend=None):draw(d,None,c,w,a,bl,blend)
def ell(x,y,rx,ry,c,ink=None,w=1,a=1,bl=0,blend=None):
    p=s.Path();p.addOval(s.Rect.MakeLTRB(x-rx,y-ry,x+rx,y+ry));draw(p,c,ink,w,a,bl,blend)
def circ(x,y,r,c,ink=None,w=1,a=1,bl=0,blend=None):ell(x,y,r,r,c,ink,w,a,bl,blend)
def rect(x,y,b,r,c,ink=None,w=1,rr=0,a=1,bl=0):
    p=s.Path();p.addRoundRect(s.Rect.MakeLTRB(x,y,b,r),rr,rr);draw(p,c,ink,w,a,bl)
def stroke(x1,y1,x2,y2,c,w=1,a=1,bl=0):line([(x1,y1),(x2,y2)],c,w,a,bl)
plus=s.BlendMode.kPlus; screen=s.BlendMode.kScreen

def glow(x,y,r,c,a=.6,stretch=1,blend=screen):
    save(x,y,0,1,stretch)
    circ(0,0,r,rad(0,0,r,c+'ff',c+'88',c+'33',c+'09',c+'00',t=[0,.21,.46,.74,1]),a=a,blend=blend); pop()

def gem(x,y,w,h,c,stroke=None,sw=1,a=1):draw([(x-w,y),(x,y-h),(x+w,y),(x,y+h),(x-w,y)],c,stroke,sw,a)

def star(x,y,r,c='fff5b8',a=1,rot=0,ratio=.68):
    save(x,y,rot,r*ratio,r)
    draw('M0 -1 Q.03 -.09 .115 -.07 L1 0 Q.13 .018 .085 .098 L0 1 Q-.028 .11 -.1 .071 L-1 0 Q-.12 -.02 -.09 -.10Z',c,a=a)
    pop()

def sparkle(x,y,r,c='ffe9a2',a=1):
    glow(x,y,2*r,c,.56*a);star(x,y,r,c,a);star(x,y,.54*r,c,.72*a,45,1);circ(x,y,.085*r,'fffee2',a=a)

def dust(n,bounds,palette,sz=(.35,1.8),a=(.24,.95),spark=.04):
    x1,y1,x2,y2=bounds
    for i in range(n):
        x=U(x1,x2); y=U(y1,y2); r=U(*sz); col=ch(palette); op=U(*a)
        if R()<spark:sparkle(x,y,r*U(3.6,8),col,op)
        else:circ(x,y,r,col,a=op)

def brush(d,col,width,alpha=1,start=.02,end=0,tilt=0,grain=.045):
    # A pressure-sensitive pen stroke, sampled on the raster canvas.
    m=s.PathMeasure(path(d),False); ll=m.getLength()
    if ll==0:return
    n=min(128,max(9,int(ll/4))); p1=[];p2=[]
    for i in range(n+1):
        t=i/n; xy,tn=m.getPosTan(t*ll)
        v=width*.5*(start*(1-t)+end*t+(1-start*(1-t)-end*t)*(sin(pi*t)**.7)*(1+tilt*(t-.5)))*(1+U(-grain,grain));dx,dy=-tn.y()*v,tn.x()*v
        p1.append((xy.x()+dx,xy.y()+dy));p2.append((xy.x()-dx,xy.y()-dy))
    draw(p1+p2[::-1],col,a=alpha)

def streak(d,col,width,n=20,op=.4):
    for i in range(n):
        save(U(-width,width),U(-width,width))
        brush(d,col,U(.35,1.6),alpha=U(.1,1)*op,grain=.4)
        pop()

def noise(w,h,scale,sy=None):
    nx=max(2,int(w/scale));ny=max(2,int(h/(sy or scale)))
    return np.asarray(Image.fromarray(rand.normal(0,1,(ny,nx)).astype(np.float32)).resize((w,h),Image.Resampling.BICUBIC))

def finish(im,distort=True,base=False):
    w,h=im.size
    if distort:
        # Granulation and dry ink edges, progressively rougher in the image than in the print area.
        v=np.array(im);yy,xx=np.mgrid[0:h,0:w].astype(np.float32)
        def shift():return (noise(w,h,8*S)*.52+noise(w,h,2.25*S)*.43+noise(w,h,.86*S)*.29)*S
        def warp():
            X=np.clip(xx+shift(),0,w-1.1);Y=np.clip(yy+shift(),0,h-1.1);x=X.astype('i');y=Y.astype('i');u=(X-x).astype('f');z=(Y-y).astype('f')
            for k in range(3):
                T=v[:,:,k]; v[:,:,k]=((T[y,x]*(1-u)+T[y,x+1]*u)*(1-z)+(T[y+1,x]*(1-u)+T[y+1,x+1]*u)*z).astype('uint8')
        warp()
        del xx,yy
        im=Image.fromarray(v)
    a=np.asarray(im); v=a[:,:,:3].astype('f')
    if base:
        n=(noise(w,h,78*S)*2.2+noise(w,h,21*S)*2.3+noise(w,h,4*S)*2.5+noise(w,h,1.35*S)*3.1+noise(w,h,.64*S)*4.7+noise(w,h,6*S,.77*S)*1.8)
        v+=n[:,:,None]*np.array([.86,1,1.13],dtype='f')
    else:
        m=noise(w,h,49*S)*.042+noise(w,h,16*S)*.036+noise(w,h,5*S)*.033+noise(w,h,2*S)*.022+noise(w,h,8*S,1.1*S)*.027
        v+=v*(255-v)*m[:,:,None]/95
        v+=(noise(w,h,2*S)*2.8+noise(w,h,1*S)*3+noise(w,h,.55*S)*2.3)[:,:,None]
    out=Image.fromarray(np.concatenate([np.clip(v,0,255).astype('uint8'),a[:,:,3:]],axis=2))
    return out

def proof(im,name,width=600):
    im.resize((width,int(width*im.height/im.width)),Image.Resampling.LANCZOS).save(root/(name+'.png'))

if __name__=='__main__':
    init();rect(0,0,800,1200,grad((100,100),(400,700),'4a1232','502914'));glow(100,100,170,'ffa256');sparkle(100,100,30);brush('M100 100 Q200 600 500 100','ffeaaa',12);proof(snap(),'try')

