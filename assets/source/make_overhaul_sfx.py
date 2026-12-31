"""Original seeded UI wind, switch, alarm and non-vocal fatigue air cues."""
from pathlib import Path
import numpy as np
from scipy import signal
import soundfile as sf
ROOT=Path(__file__).resolve().parents[1]/'audio'
SR=44100;rng=np.random.default_rng(93017)
def save(name,x):
    x=np.asarray(x,dtype=float);x-=x.mean()
    n=min(180,len(x)//4);x[:n]*=np.linspace(0,1,n);x[-n:]*=np.linspace(1,0,n)
    x*=.56/(max(abs(x))+1e-9)
    sf.write(ROOT/(name+'.wav'),x,SR,subtype='PCM_16')
    print(name,len(x)/SR,'seconds; peak',float(max(abs(x))))
def noise(duration,low,high):
    x=rng.normal(0,1,int(duration*SR))
    return signal.sosfilt(signal.butter(3,[low,high],btype='bandpass',fs=SR,output='sos'),x)
t=np.arange(int(.35*SR))/SR
save('clap_wind',noise(.35,130,3900)*np.sin(np.pi*t/.35)**1.4)
t=np.arange(int(.12*SR))/SR
save('lamp_click',noise(.12,400,6200)*np.exp(-t*70)+.16*np.sin(2*np.pi*130*t)*np.exp(-t*65))
t=np.arange(int(.62*SR))/SR
envelope=np.exp(-((t-.15)/.09)**2)+.60*np.exp(-((t-.43)/.10)**2)
save('fatigue_air',noise(.62,450,2400)*envelope)
t=np.arange(int(.8*SR))/SR
gate=((t%.25)<.12).astype(float)
save('deadline_alarm',np.sin(2*np.pi*880*t)*gate*.40+np.sin(2*np.pi*1760*t)*gate*.10)
