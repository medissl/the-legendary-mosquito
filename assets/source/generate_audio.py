"""Seeded non-musical Foley/synthesis, 48 kHz PCM. No external samples."""
from pathlib import Path
import json
import numpy as np
import wave
from scipy.signal import butter, sosfilt

OUT=Path(__file__).resolve().parents[1]/'audio'
OUT.mkdir(exist_ok=True)
rng=np.random.default_rng(1812)
SR=48000
reports=[]

def save(name, data, loop=False):
    data=data-np.mean(data)
    if not loop:
        n=min(120,len(data)//3)
        data[:n]*=np.linspace(0,1,n)
        data[-n:]*=np.linspace(1,0,n)
    data=data/max(float(np.max(np.abs(data))),1e-9)*.52
    pcm=(data*32767).astype('<i2')
    with wave.open(str(OUT/(name+'.wav')),'wb') as f:
        f.setnchannels(1);f.setsampwidth(2);f.setframerate(SR);f.writeframes(pcm.tobytes())
    reports.append(dict(file=name+'.wav',seconds=len(data)/SR,peak_db=float(20*np.log10(np.max(np.abs(data)))),dc=float(np.mean(data)),loop=loop,seam=float(abs(data[-1]-data[0]))))

# Integer-frequency components and periodic modulation give a seamless 2-second wingbeat.
t=np.arange(SR*2)/SR
phase=2*np.pi*515*t+.14*np.sin(2*np.pi*7*t)
buzz=(.52*np.sin(phase)+.25*np.sin(phase*2)+.12*np.sin(phase*3)+.055*np.sin(phase*5))
buzz*=.74+.13*np.sin(2*np.pi*11*t)+.07*np.sin(2*np.pi*19*t)
save('wingbeat',buzz,True)
for i in range(3):
    t=np.arange(int(SR*.24))/SR
    n=rng.normal(0,1,len(t))
    high=sosfilt(butter(2,950,fs=SR,btype='highpass',output='sos'),n)
    low=sosfilt(butter(2,1900,fs=SR,btype='lowpass',output='sos'),n)
    snap=high*np.exp(-t*83)+low*.58*np.exp(-t*29)
    body=np.sin(2*np.pi*(155+i*13)*t)*np.exp(-t*44)*.6
    save('clap_'+str(i+1),snap+body)
t=np.arange(int(SR*.22))/SR
n=sosfilt(butter(2,[600,5500],fs=SR,btype='bandpass',output='sos'),rng.normal(0,1,len(t)))
save('dodge',n*np.sin(np.pi*t/.22)**2*.5)
t=np.arange(int(SR*.19))/SR
n=sosfilt(butter(2,1300,fs=SR,btype='lowpass',output='sos'),rng.normal(0,1,len(t)))
save('squish',n*np.exp(-t*28)+.3*np.sin(2*np.pi*83*t)*np.exp(-t*35))
(OUT/'qa.json').write_text(json.dumps(reports,indent=2))
print(json.dumps(reports,indent=2))
