"""86 s, 43 bars at 120. Old paper waltz over a four-beat orchestral pulse.
Original leitmotif in G minor, transposed to major for the victory.
"""
from pathlib import Path
import random, math
import numpy as np
from scipy import signal
from scipy.io import wavfile
import tinysoundfont as ts
R=Path(__file__).resolve().parent;sr=48000;N=86*sr
rng=np.random.default_rng(1726);rd=random.Random(1726)
font=(R.parent/'work/pylib/pretty_midi/TimGM6mb.sf2').read_bytes()
changes={
'g':(31,[50,55,58,62,67,70,74,79,82]),'e':(39,[51,55,58,63,67,70,75,79,82]),
'b':(34,[53,58,62,65,70,74,77,82,86]),'d':(38,[50,54,57,62,66,69,74,78,81]),
'c':(36,[51,55,60,63,67,72,75,79,84]),'f':(41,[53,57,60,65,69,72,77,81,84]),
'a':(33,[51,57,60,63,69,72,75,81,84]),'G':(31,[50,55,59,62,67,71,74,79,83]),
'B':(35,[50,55,59,62,67,71,74,79,83]),'C':(36,[52,55,60,64,67,72,76,79,84])}
prog=('gd' 'ge' 'bgcdbf' 'egbf' 'd' 'gg' 'ce' 'ad' 'gd' 'ge' 'bf' 'ce' 'd' 'gebf' 'd' 'ge' 'cd' 'd' 'CGG');assert len(prog)==43,(len(prog),prog)
tracks={};
def note(id,start,p,vel,length):
    if start>85.68:return
    i=max(0,int(start*sr));j=max(i+1,min(N-1,i+int(length*sr)));v=max(4,min(125,round(vel+rd.uniform(-2,2))))
    tracks.setdefault(id,[]).extend([(i,1,p,v),(j,0,p,0)])
# Timed scale degrees; the five notes return as the final card returns.
phrases=[[(0,4,3),(3,2,1),(4,3,2),(6,5,2)],[(0,4,2),(2,5,1),(3,6,1),(4,3,3),(7,2,1)],[(0,3,3),(3,1,1),(4,3,1),(5,4,1),(6,5,2)],[(0,6,3),(3,5,1),(4,4,4)],[(0,4,3),(3,6,1),(4,5,2),(6,3,2)],[(0,2,2),(2,4,2),(4,5,3),(7,6,1)],[(0,5,1),(1,3,1),(2,4,2),(4,2,2),(6,1,2)],[(0,3,2),(2,4,1),(3,5,1),(4,6,4)]]
for b,ch in enumerate(prog):
    low,q=changes[ch];t=2*b;intro=b in (0,1);mirror=15<=b<=22;hush=35<=b<=38;end=b>=40
    v=53 if intro else 65 if b<10 else 72 if b<15 else 60 if mirror else 77 if b<=34 else 52 if hush else 85
    if b==42:continue
    long=2.85 if b==41 else 1.83 if b!=39 else 1.03
    for j,p in enumerate(q[:4]):note('velvet',t+j*.014,p,v-j*2,long)
    note('bass',t,low,v+9,1.8 if intro or hush or end else .83)
    if b in [0,2,7,10,13,14,15,17,19,21,23,25,27,29,30,32,34,35,38,39,40,41]:
        note('gong',t,q[3],75 if not hush else 55,1.45)
    if end:
        for j,p in enumerate(q[:7]):note('harp',t+.081*j,p+12,85-j,1.07)
        for j,p in enumerate(q[:4]):note('horns',t+j*.011,p,72-j*3,long)
        for j,p in enumerate(q[4:7]):note('strings',t+.022*j,p,74-j*3,long)
        for j,p in enumerate(q[4:8]):note('celesta',t+.41*j,p+12,95-j*4,1.1)
        note('drums',t,43 if b==41 else 48,105,.86)
        continue
    if intro:
        for i,k in enumerate(([7,6,4,2,3,1,0] if not b else [1,2,3,4,5,6,7])):
            note('celesta',t+.061+i*.218,q[k]+12,91-i*4 if not b else 58+i*4,.44)
            if not i%2:note('harp',t+i*.218,q[k],88,.49)
        continue
    if hush:
        for j in (0,3,6):note('pizz',t+j*.25,q[j//3]+12,67-j,.22)
        if b in (35,36,38):
            for i in range(4):note('celesta',t+i*.33,q[[5,3,2,4][i]]+12,75-4*i,.62)
        continue
    if not mirror:
        note('bass',t+1,low+(7 if b%2 else 0),v-1,.45)
        note('bass',t+1.5,low+12,v-8,.36)
    else:
        for pitch in [q[0],q[2]]:note('voices',t+.034,pitch,58,1.86)
        note('bass',t+1.5,low,v-6,.33)
    for j in range(8):
        if b==39 and j>=4:continue
        if not mirror or b%2:
            d=[0,2,3,4,5,4,3,2] if b%2==0 else [1,2,3,5,6,3,5,4]
            note('harp',t+.25*j+.005,q[d[j]]+(12 if b in (7,13,27,30) else 0),74+(8 if j%4==0 else -6),.36)
        if 4<=b<10 or mirror:
            if j in (0,3,4,6):note('pizz',t+.25*j,q[[0,1,2,1,0,3,2,4][j]],91 if j%4==0 else 77,.19)
        if b<4 or 9<=b<=14 or 23<=b<35 or b in (15,17,19,21,39):
            note('stacc',t+.25*j+.002,q[[1,3,1,2,1,3,2,3][j]]-12,([96,66,77,88,87,73,83,67][j]),.162)
            if j in (0,3,6):note('stacc',t+.25*j,q[3],86,.19)
    if b in [3,6,9,12,14,16,18,20,22,26,29,32,34]:
        for j in range(8):note('harp',t+1+.125*j,q[j]+12,56+j*4,.43)
    if b<15 or b>=23:
        for i,k,dur in phrases[(b-2 if b<15 else b-23)%8]:
            if b==39 and i>=4:continue
            if b<10 or 12<=b<=14 or b in (23,25,28,30,32,34):note('celesta',t+i*.25,q[k]+12,82,.25*dur-.035)
            if 4<=b<14:note('wood',t+i*.25+.019,q[k]+(12 if k<=1 else 0),77,.25*dur-.03)
            if b in (2,3,10,12,14) or b>=23:
                note('horns',t+i*.25,q[k]-12,86,.25*dur-.043)
                if b>=26 or b==2 or b==10:note('strings',t+i*.25+.015,q[k],85,.25*dur-.028)
    else:
        for j in [0,3,6]:
            note('celesta',t+.25*j,q[[4,2,5][j//3]]+12,69,.53)
            note('horns',t+.25*j,q[3]-12,71,.35)
    if b in [2,3,10,12,14,15,17,19,21,23,25,27,28,29,30,32,33,34,39] or b>=23:
        for j in [0,3,6]:
            if b==39 and j>3:break
            note('drums',t+j*.25,low+(12 if low<35 else 0),94 if j==0 else 78,.46)
for t in [3.48,7.43,19.48,25.48,29.48,33.48,37.48,41.48,45.48,53.48,59.48,69.48,78.5,81.47]:
    for i in range(4):note('drums',t+.119*i,43,52+9*i,.106)
config={'velvet':(49,.024,72),'bass':(43,.036,63),'pizz':(45,.021,39),'harp':(46,.019,81),'celesta':(8,.023,55),'wood':(73,.022,77),'voices':(52,.012,70),'horns':(60,.034,71),'strings':(48,.024,41),'stacc':(48,.026,51),'gong':(14,.013,59),'drums':(47,.033,63)}
score=np.zeros((N,2),dtype=np.float32)
for label,(pg,level,pan) in config.items():
    synth=ts.Synth(samplerate=sr);sf=synth.sfload(font);synth.program_select(0,sf,0,pg);synth.control_change(0,10,pan)
    data=np.zeros_like(score);n=0
    for i,on,p,v in sorted(tracks[label]+[(N,0,1,0)]):
        if i>n:data[n:i]=np.frombuffer(synth.generate(i-n),dtype=np.float32).reshape(-1,2);n=i
        if on:synth.noteon(0,p,v)
        else:synth.noteoff(0,p)
    del synth
    rms=np.sqrt(np.mean(data.reshape(-1,sr//4,2)**2,axis=(1,2)));base=np.quantile(rms[rms>max(rms)*.08],.80)
    print(label,round(float(base),4),flush=True);score+=data*(level/max(base,.0001))
for ch in [0,1]:
    tm=np.arange(sr*2)/sr;ir=rng.normal(0,1,len(tm))*np.exp(-tm*3.39);ir[:1740]=0;ir/=np.linalg.norm(ir)
    wet=signal.oaconvolve(score[:,ch],ir.astype('f'),mode='full')[:N]
    score[:,ch]+=.32*signal.sosfilt(signal.butter(2,[190,8600],fs=sr,btype='bandpass',output='sos'),wet)
wavfile.write(R/'score.wav',sr,score)
