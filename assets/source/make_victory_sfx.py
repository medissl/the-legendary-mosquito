"""Original seeded non-musical impact, record-scratch and tiny sparkle cues."""
from pathlib import Path
import numpy as np
from scipy import signal
import soundfile as sf
ROOT=Path(__file__).resolve().parents[1]/'audio';SR=44100
rng=np.random.default_rng(73194)
def save(name,x):
    x=np.asarray(x);x-=x.mean();n=min(180,len(x)//4)
    x[:n]*=np.linspace(0,1,n);x[-n:]*=np.linspace(1,0,n)
    x*=.48/(np.max(np.abs(x))+1e-9)
    sf.write(ROOT/(name+'.wav'),x,SR,subtype='PCM_16')
t=np.arange(int(.72*SR))/SR
thump=np.sin(2*np.pi*(78*t-29*t*t))*np.exp(-t*10)
noise=signal.sosfilt(signal.butter(2,380,fs=SR,output='sos'),rng.normal(0,1,len(t)))
save('impact_thud',thump+noise*np.exp(-t*19)*.70)
t=np.arange(int(.30*SR))/SR
scratch=signal.sosfilt(signal.butter(2,[450,4700],btype='bandpass',fs=SR,output='sos'),rng.normal(0,1,len(t)))
scrub=(.25+.75*np.sin(2*np.pi*(8*t+42*t*t))**2)*np.sin(np.pi*t/.30)**.5
save('record_scratch',scratch*scrub+.15*signal.sawtooth(2*np.pi*(1600*t-1900*t*t))*scrub)
t=np.arange(int(.65*SR))/SR
save('baby_chime',(np.sin(2*np.pi*2093*t)+.23*np.sin(2*np.pi*5480*t))*np.exp(-t*8))
print('Wrote impact_thud, record_scratch, baby_chime')
