"""Original, deterministic non-musical combat Foley. No downloaded samples."""
from pathlib import Path
import numpy as np
from scipy.signal import butter, sosfilt
import soundfile as sf

RATE=44100
ROOT=Path(__file__).resolve().parents[2]
rng=np.random.default_rng(7341)
def save(name, signal):
    signal=np.tanh(signal)*.85
    signal*=.50/max(.001,np.max(np.abs(signal)))
    sf.write(ROOT/'assets'/'audio'/f'{name}.wav',signal,RATE,subtype='PCM_16')
    print(f'{name}: {len(signal)/RATE:.2f}s, peak {20*np.log10(np.max(np.abs(signal))):.1f} dBFS')

t=np.arange(int(.32*RATE))/RATE
noise=sosfilt(butter(3,[1900,11000],btype='bandpass',fs=RATE,output='sos'),rng.normal(size=len(t)))
shing=(noise*.32+np.sin(2*np.pi*(2900*t-1500*t*t))*.12)*np.exp(-t*15)*np.minimum(t/.004,1)
save('samurai_shing',shing)
t=np.arange(int(.48*RATE))/RATE
clatter=np.zeros_like(t)
for at,decay in [(0,1),(.065,.6),(.14,.45),(.24,.22)]:
    x=np.maximum(t-at,0); env=np.where(t>=at,np.exp(-x*42)*decay,0)
    clatter+=env*(rng.normal(size=len(t))*.17+sum(np.sin(2*np.pi*f*x)*.06 for f in [690,1183,2237,3599]))
save('armor_clatter',clatter)
t=np.arange(int(.47*RATE))/RATE
# A sliding rubber/air whistle, intentionally a short effect rather than a tune.
frequency=1100*np.exp(-t*3)+180+np.sin(t*55)*60*np.exp(-t*6)
phase=np.cumsum(frequency)*2*np.pi/RATE
save('pants_boing',(np.sin(phase)*.25+np.sin(phase*2.02)*.04)*np.sin(np.pi*t/.47)**1.8)
