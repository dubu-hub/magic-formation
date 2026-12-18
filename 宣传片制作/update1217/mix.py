"""Stereo foley, spell transitions, and the game chime against the original score."""
from pathlib import Path
import math,numpy as np
from scipy.io import wavfile
from scipy import signal
R=Path(__file__).resolve().parent;sr,score=wavfile.read(R/'score.wav');N=len(score);fx=np.zeros_like(score);rng=np.random.default_rng(921)
pi=np.pi
def lay(at,y,g=1,pan=.5):
    start=round(at*sr);a=max(0,start);b=min(N,start+len(y));u=y[a-start:b-start]
    if u.ndim==1:
        p=pan if np.isscalar(pan) else pan[a-start:b-start]
        u=np.stack((u*np.sqrt(2*(1-p)),u*np.sqrt(2*p)),axis=1)
    fx[a:b]+=g*u

def band(n,lo,hi):
    a=signal.sosfilt(signal.butter(2,[lo,hi],btype='bandpass',fs=sr,output='sos'),rng.normal(0,1,n));return a/(a.std()+.00001)
def sweep(at,length=.73,g=.032,pan=.5,flip=False):
    n=int(sr*length);x=np.arange(n)/n
    y=band(n,106,451)*.76+band(n,764,3830)*(.16+.34*x)+band(n,6000,12700)*.12
    y*=np.sin(x*pi)**.55*np.exp(-np.abs((x-.69)*5.87)**1.63)
    lay(at-length*.69,y,g,np.clip(pan+(.42 if not flip else -.42)*(x-.46),.06,.94))
def hit(at,g=.20,hz=52):
    x=np.arange(int(1.71*sr))/sr
    y=np.sin(2*pi*(hz*x+4.9*(1-np.exp(-21*x))))*np.exp(-4.9*x)+.52*np.sin(2*pi*(hz*1.78*x+2.3*(1-np.exp(-43*x))))*np.exp(-11*x)
    y+=band(len(x),180,2450)*.28*np.exp(-x*33)
    lay(at,y*(1-np.exp(-455*x)),g)
def chimes(at,seq,g=.026,gap=.084):
    for j,key in enumerate(seq):
        x=np.arange(int(1.36*sr))/sr;freq=440*2**((key-69)/12)
        w=(np.sin(2*pi*freq*x)+.26*np.sin(2*pi*freq*2.005*x)+.113*np.sin(2*pi*freq*3.98*x))
        lay(at+j*gap,w*(1-np.exp(-x*137))*np.exp(-x*5.32),g*(1-j*.065),.23+.094*j)
def cast(at,kind=0):
    sweep(at,1.21,.076,.5,kind==1);hit(at,.27,48 if kind!=2 else 42)
    x=np.arange(int(sr*1.75))/sr
    pitch=[366,689,203][kind]
    y=np.sin(2*pi*(pitch*x+420*x**2.5)+.8*np.sin(x*49))+np.sin(2*pi*(pitch*1.498*x+529*x**2.15))
    y*=np.exp(-abs((x-.726)*4.3)**2)*.018
    lay(at-.80,y,1,.14+.71*np.clip(x,0,1))
    wash=band(len(x),2600,9100)*np.exp(-2.85*x)*.022
    lay(at,wash);chimes(at+.011,[[79,86,91,94,98],[91,94,98,103],[86,81,74,69]][kind],.032,.078)
    if kind==2:
        for i in range(1,4):sweep(at-.7+i*.17,.38,.029,.42+(i%2)*.20,True)
    if kind==1:
        for j in range(31):
            x=np.arange(6700)/sr;w=np.sin(2*pi*rng.uniform(2016,8174)*x)*np.exp(-x*64)*np.sin(np.minimum(x*870,1)*pi/2)
            lay(at+rng.uniform(0,.66),w,.026,rng.uniform(.15,.85))

def card(at,pan=.5,amp=.040):
    x=np.arange(9600)/sr
    w=(band(len(x),440,1270)*.63+band(len(x),1700,6800)*.57)*np.exp(-np.abs((x-.054)*39)**1.4)
    w+=.27*band(len(x),430,3600)*np.exp(-np.abs((x-.094)*160)**1.4)
    lay(at-.054,w,amp,pan)
rate,beep=wavfile.read(R.parent.parent/'godot/assets/ui/chime.wav');beep=signal.resample_poly(beep.astype(float)/32768,sr,rate)
for at in [10.45,11.25,14.38,15.41,17.23,18.32,26.75,46.4,50.39,54.12,55.47,56.82,60.66,64.07,66.14,68.19,76.32,78.07,80.19]:lay(at,beep,.63)
for at,kind in [(4,0),(28,1),(46,2)]:cast(at,kind)
for t in [0,.86,8,11.24,14,15.41,18.3,20,22,24,26,29,30,34,38,42,47.43,50.4,54,58,60,64,66,68,69,70.49,75,76.32,78,79.10,80,82]:
    strong=t in (0,20,30,60,70.49,79.10,80,82)
    if t:sweep(t,.94 if strong else .537,.052 if strong else .026,flip=int(t)%4==2)
    hit(t,.22 if strong else .113,44 if t in (0,70.49,75) else 54)
for t in [4.42,8.3,11.28,15.5,18.38,20.13,22.0,24.0,29.23,50.43,60.61,61.72,64.13,76.38,80.03,82.15]:chimes(t,[79,82,86,91] if t<78 else [79,83,86,91],.0245)
for t in [4.1,20,22,24,30,82.1]:
    for j in range(4):card(t+.132*j,.20+.2*j,.035)
for t in [14.18,17.16,46.48,50.32,50.53,54.25,55.57,56.88,66.13,68.08,76.32]:card(t)
for j in range(11):card(60.32+j*.122,.79-j*.058,.045)
for i,t in enumerate([28.43,29.47,35.37,39.27,43.52,47.43,53.63,54.76,56.10,57.48,67.16,68.66,69.47,79.10]):
    sweep(t,.58,.051,.45);hit(t,.21,47+(i%4)*6)
    x=np.arange(int(.85*sr))/sr;freq=[1367,952,311,119,536,1830][i%6]
    ribbon=np.sin(2*pi*freq*(x+.011*np.sin(59*x))+.32*np.sin(199*x))
    lay(t-.018,(.51*band(len(x),710,7400)+ribbon)*np.exp(-x*9.12)*np.minimum(1,x*94),.044,.37+i%2*.26)
    if i in (2,3,4):
        lay(t,band(len(x),193,890)*np.exp(-x*4),.035,.57)
        chimes(t,[74,70,67],.03,.15)
# The exhaustion warning has a low double pulse at the edge of the mix.
for t in [70.48,72.13,73.68,75.15,76.13,77.19,77.93]:
    hit(t,.112,58);hit(t+.18,.070,72)
for t in [79.14,80.0,82.0]:
    x=np.arange(int(2.4*sr))/sr;lay(t,band(len(x),2200,9900)*np.exp(-x*2.66),.027)
# Reflections persist across visual cuts.
for ch in [0,1]:
    tm=np.arange(int(1.28*sr))/sr;ir=rng.normal(0,1,len(tm))*np.exp(-tm*4.3);ir[:1140]=0;ir/=np.linalg.norm(ir)
    fx[:,ch]+=.21*signal.oaconvolve(fx[:,ch],ir.astype('f'),mode='full')[:N]
t=np.arange(N)/sr
vol=np.interp(t,[0,3.5,4,7.9,8,11,14,20,26,29,30,34,46,50,54,58,60,67,70,74,76,77.9,78.3,78.94,79.16,79.7,80,82,84.5,85.94],[.91,.80,1.0,1.01,.92,.93,1.01,1.02,.86,.91,.96,1.02,.97,.91,1.01,.82,1.0,.95,.84,.86,.87,.58,.45,.10,.5,.85,1.11,1.05,.95,0])
mix=score*vol[:,None]+fx*.86
mix=signal.sosfilt(signal.butter(2,36,btype='highpass',fs=sr,output='sos'),mix,axis=0);
rms=np.sqrt(np.mean(mix.reshape(-1,sr,2)**2,axis=(1,2)));print(np.round(rms,3))
# Soft saturation plus a short true-silence tail.
mix=.88*np.tanh(mix*(.207/np.mean(rms)));mix*=np.interp(t,[0,.012,84.98,85.94,86],[0,1,1,0,0])[:,None]
wavfile.write(R/'mix.wav',sr,(mix*32767).astype('<i2'))
