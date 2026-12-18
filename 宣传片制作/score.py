"""Original score, 120 bpm / 36 bars. Print a 48 kHz stereo master with the recorded UI track."""
from pathlib import Path
import json, math, random, wave
import numpy as np
from scipy import signal
from scipy.io import wavfile
import tinysoundfont as ts
R=Path(__file__).resolve().parent; W=R/'work'; sr=48000; N=72*sr
rng=np.random.default_rng(781);rd=random.Random(32)
font=(W/'pylib/pretty_midi/TimGM6mb.sf2').read_bytes()
# Root of bass, treble voicings, ascending harp degrees
chords={'d':(38,[53,57,62,65,69,74,77,81]),'b':(34,[53,58,62,65,70,74,77,82]),'f':(41,[53,57,60,65,69,72,77,81]),'c':(36,[52,55,60,64,67,72,76,79]),'g':(31,[50,55,58,62,67,70,74,79]),'a':(33,[52,57,61,64,69,73,76,81]),'e':(40,[52,55,58,62,64,67,70,74]),'D':(38,[54,57,62,66,69,74,78,81])}
prog='d d b f c g b a d f g a b c d d b g a d c b a g b d b c d g a b c a D D'.split();assert len(prog)==36
tracks={}
def note(name,t,p,v,d):
    if t>=71.92: return
    t=max(0,t);v=max(4,min(124,int(v+rd.uniform(-3,3))))
    tracks.setdefault(name,[]).extend([(int(t*sr),1,int(p),v),(min(N-1,int((t+d)*sr)),0,int(p),0)])
def tune(name,b,notes,vel,shift=0):
    k=0
    for pair in notes:
        n,l=pair if type(pair)==tuple else (pair,1)
        if n:note(name,b*2+k*.25+rd.uniform(-.004,.004),n+shift,vel-(k%4)*2,.25*l-.047)
        k+=l
    assert k==8,(b,k)
# A call of two rising fourths, answered by descending thirds.
mel=[[(69,2),74,76,(77,3),76],[(74,3),70,(65,2),(69,2)],[(72,2),69,65,(72,3),77],[(76,3),74,(72,2),(67,2)],[(67,2),70,74,(79,2),77,74],[(77,2),74,70,(65,2),70,74],[(73,3),69,(64,2),69,73]]
for i,m in enumerate(mel):tune('celesta',1+i,m,89,12 if i in (0,2,4,6) else 12)
for b,m in enumerate([[(77,3),76,74,69,(65,2)],[(69,2),72,77,(81,2),(77,2)],[(79,2),74,70,(67,3),74],[(76,2),(73,2),69,73,76,81],[(82,2),(77,2),74,70,74,77],[(79,2),(76,2),72,76,79,84]],8):
    tune('flute',b,m,85);tune('celesta',b,m,73,12 if b%2==0 else 0)
answer=[[(62,3),65,(69,2),(74,2)],[(70,3),69,(65,2),(62,2)],[(67,2),70,74,(79,2),(74,2)],[(76,3),73,(69,4)],[(74,3),76,(77,2),76,74],[(72,2),67,64,(67,2),(72,2)],[(70,3),74,(77,2),(74,2)],[(73,2),69,64,(69,2),(73,2)],[(74,3),70,(67,2),(62,2)],[(65,2),70,74,(77,2),(82,2)],[(81,2),77,74,(69,2),74,77],[(82,3),81,(77,2),(74,2)],[(79,2),(76,2),72,76,79,84],[(81,2),77,74,(69,2),(74,2)],[(79,3),77,(74,2),(70,2)],[(69,2),(73,2),(76,2),(81,2)],[(82,3),81,(77,2),(74,2)],[(79,3),76,(72,2),(67,2)],[(69,2),73,76,(81,2),85,88]]
for b,m in enumerate(answer,15):
    tune('hns',b,m,85 if b<24 else 95,-12 if b>=17 else 0)
    if b in [16,18,19,21,23,24,26,27,28,29,30,31,32,33]: tune('vln',b,m,82 if b<24 else 95)
    if b in [15,19,21,23,25,26,27,29,31,33]: tune('celesta',b,m,78,12 if b in [15,19,21,23] else 0)
for b,ch in enumerate(prog):
    low,q=chords[ch];t=b*2
    drive=1 if b in range(8,14) or b in range(15,34) else 0
    if b==35:continue
    power=75 if b==0 else 54 if b<8 else 64 if b<14 else 45 if b==14 else 73 if b<25 else 82 if b<34 else 86
    sustain=2.78 if b==34 else 1.79 if b!=33 else 1.42
    for j,p in enumerate(q[:3]):note('pad',t+.015*j,p,power-j*3,sustain)
    note('bass',t,low,power+9,sustain if not drive else .82)
    if drive:
        note('bass',t+1,low+(0 if b%4==0 else 7),power+2,.42)
        note('bass',t+1.50,low+12,power-6,.31)
    if b in [0,1,3,5,8,12,14,15,19,22,25,26,28,30,31,33,34]:
        note('chime',t,q[2]+12,70 if b<28 else 79,1.65)
    if b==0:
        for j,p in enumerate([86,81,77,74,69,65,62,57]): note('harp',.11+j*.095,p,85-j*3,.67)
        continue
    if b==34:
        for j,p in enumerate([50,57,62,66,69,74,78,81,86]):note('harp',t+.077*j,p,95-j,.99)
        for j,p in enumerate([74,81,86,90]):note('celesta',t+[0,.5,1,1.5][j],p,92-j*6,1.36)
        for p in [50,57,62,66]:note('hns',t,p,81,2.4)
        for p in [69,74]:note('vln',t,p,78,2.65)
        continue
    if b==14:
        for k in [0,1,2,3,4,5,6,7]:note('harp',t+.24*k,q[k],69+k*3,.50)
        continue
    rhythm=[0,2,3,4,5,4,3,2] if b%2==0 else [1,2,3,4,6,5,4,3]
    for k,idx in enumerate(rhythm):
        if b==33 and k>=6:continue
        if not drive or b<15 or b%3==0 or b>=31:
            note('harp',t+.25*k+rd.uniform(0,.013),q[idx],(77 if k%4==0 else 63)+b*.34,.38)
        if drive:
            note('short',t+.25*k+.008,q[[0,2,1,2,0,2,1,3][k]]-12,([91,60,70,87,68,70,85,62][k])+(5 if b>23 else -5),.145)
            if b>=19 and k in (0,3,6):note('short',t+.25*k,q[2],80,.167)
        if b<8 and k in (0,3,6):note('pizz',t+.25*k,q[[0,1,2][k//3]]-12,87,.21)
    if b in [4,7,11,13,18,21,24,27,30,33]:
        for j in range(8):note('harp',t+1+j*.125,q[j]+12,52+3*j,.37)
for t in [0,1.67,5,8.54,10,16,17.60,20,24,28,29.5,35,37.3,40.61,44,47.77,50,52,56.76,58,62,65,68]:
    root=chords[prog[int(t//2)]][0]
    note('timp',t,root+12 if root<34 else root,104,.56)
for b in list(range(8,14))+list(range(15,34)):
    r=chords[prog[b]][0];r+=12 if r<34 else 0
    for i in ([0,.75,1.5] if b%2==0 else [0,1,1.5]):
        if b==33 and i>=1.5:continue
        note('timp',2*b+i,r+(7 if i==.75 else 0),84 if i==0 else 69,.31)
for t in [19.5,23.5,27.5,34.5,43.5,49.5,51.5,57.5,61.5,67]:
    for j in range(4):note('timp',t+j*.119,45,57+j*9,.106)
# Independent stems, with natural stereo panning and short hall reflections.
config={'celesta':(8,.027,56),'harp':(46,.022,78),'pizz':(45,.020,42),'short':(48,.037,49),'pad':(49,.032,72),'flute':(73,.026,60),'bass':(43,.040,65),'hns':(60,.036,80),'vln':(48,.035,47),'chime':(14,.014,68),'timp':(47,.034,63)}
score=np.zeros((N,2),dtype=np.float32)
for label,(pg,level,pan) in config.items():
    s=ts.Synth(samplerate=sr);sf=s.sfload(font);s.program_select(0,sf,0,pg);s.control_change(0,10,pan)
    data=np.zeros_like(score);n=0
    for i,on,p,v in sorted(tracks[label]+[(N,0,1,0)]):
        if i>n:data[n:i]=np.frombuffer(s.generate(i-n),dtype=np.float32).reshape(-1,2);n=i
        if on:s.noteon(0,p,v)
        else:s.noteoff(0,p)
    del s
    rms=np.sqrt(np.mean(data.reshape(-1,sr//4,2)**2,axis=(1,2)));base=np.quantile(rms[rms>max(rms)*.08],.78)
    print(label,round(float(base),4),flush=True);score+=data*(level/max(base,.0001))
# Stereo hall; delay the energy relative to the plucks to keep their transients intact.
for chan in (0,1):
    time=np.arange(sr*2)/sr;ir=rng.normal(0,1,len(time))*np.exp(-time*3.7);ir[:int(sr*.032)]=0;ir/=np.linalg.norm(ir)
    wet=signal.oaconvolve(score[:,chan],ir.astype('f'),mode='full')[:N]
    score[:,chan]+=.29*signal.sosfilt(signal.butter(2,[170,8100],fs=sr,btype='bandpass',output='sos'),wet)
fx=np.zeros_like(score)
def overlay(t,y,amp=1,pan=.5):
    a=round(t*sr);l=min(N-a,len(y));u=y[:l];
    if u.ndim==1:u=u[:,None]*np.array([math.sqrt(2*(1-pan)),math.sqrt(2*pan)])
    fx[a:a+l]+=u*amp

def whoosh(t,dur,amp,pan=.5):
    n=int(sr*dur);u=np.arange(n)/n;v=rng.normal(0,1,n)
    air=signal.sosfilt(signal.butter(2,[400,6500],fs=sr,btype='bandpass',output='sos'),v)
    low=signal.sosfilt(signal.butter(2,[100,650],fs=sr,btype='bandpass',output='sos'),v)
    y=(air*(.25+u*.37)+low*3.8)*np.exp(-abs((u-.72)*5)**1.39)*np.sin(np.pi*u)**.4
    overlay(t-.72*dur,y,amp/np.max(abs(y)),pan)

def hit(t,power):
    x=np.arange(int(1.7*sr))/sr
    y=np.sin(2*np.pi*(47*x+3.4*(1-np.exp(-x*25))))*np.exp(-4.9*x)+.42*np.sin(2*np.pi*(93*x+1.8*(1-np.exp(-x*31))))*np.exp(-9*x)
    overlay(t,y*(1-np.exp(-175*x)),power)

def stars(t,tones):
    for j,pitch in enumerate(tones):
        x=np.arange(sr)/sr;hz=440*2**((pitch-69)/12)
        y=(np.sin(2*np.pi*hz*x)+.21*np.sin(2*np.pi*hz*2.003*x))*np.exp(-5.4*x)*(1-np.exp(-110*x))
        overlay(t+j*.083,y,.021-j*.0015,.24+.09*j)
for t in [1.68,2,5,10,16,20,24,28,29.5,35,40.62,44,47.75,50,52,56.77,58,62,65,68]:
    whoosh(t,.87 if t in (24,28,50,52,62,68) else .54,.16 if t in (1.68,5,24,28,50,52,56.77,62,68) else .094)
    hit(t,.24 if t in (1.68,24,28,50,52,56.77,62,68) else .135)
hit(0,.17)
for t in [24,50]:
    for j in range(1,8 if t==24 else 4): whoosh(t+.5*j,.27,.12,.27 if j%2 else .73)
for t in [5.12,8.55,17.62,24.02,29.54,37.32,40.63,47.78,56.78,62.14,65.15,68.11]:stars(t,chords[prog[int(t//2)]][1][2:7])
for t in [24,28,50,52,58,62,68]:
    x=np.arange(int(sr*2.23))/sr
    noise=signal.sosfilt(signal.butter(2,[3200,11500],fs=sr,btype='bandpass',output='sos'),rng.normal(0,1,len(x)))
    overlay(t,noise*np.exp(-x*2.72),.023)
# Actual recorded chimes, placed at the edit's source-frame offsets (preserve pitch).
_,raw=wavfile.read(W/'foley.wav');raw=raw.astype('f')/32768
marks=[int(line.split('\t')[0]) for line in (W/'play/marks.tsv').read_text(encoding='utf-8').splitlines()]
for a,b,src,rate,*_ in json.loads((R/'cut/src/edl.json').read_text(encoding='utf-8-sig')):
    if src<0:continue
    for tick in marks:
        t=a+(tick-src)/(30*rate)
        if t>=a and t<b-.003:overlay(t,raw[tick*1600:tick*1600+12800],.81 if 20<=t<24 else 1.22)
# Shape the last cadence and give room to the game sounds.
x=np.arange(N)/sr
volume=np.interp(x,[0,1.6,2,5,10,16,20,23.9,24,27.6,28,29.8,30,37,44,50,52,56,58,61.7,62,65,67.5,67.91,68,70,71.88,72],[.91,.85,1.1,1.1,1.03,1.04,.95,.88,1,1,.88,.83,1,1,1.025,.92,.89,1.03,1.05,1.07,1.03,.96,.94,.56,1.08,1,.88,0])
mix=score*volume[:,None]+fx
mix=signal.sosfilt(signal.butter(2,32,btype='highpass',fs=sr,output='sos'),mix,axis=0)
vol=np.sqrt(np.mean(mix.reshape(-1,sr,2)**2,axis=(1,2)));print('RMS by second:',np.round(vol,3),flush=True)
mix=.93*np.tanh(mix*(.182/np.mean(vol)))
mix*=np.interp(x,[0,.009,70.34,71.94,72],[0,1,1,0,0])[:,None]
wavfile.write(W/'master.wav',sr,(mix*32767).astype('<i2'));print('Master ready',flush=True)
