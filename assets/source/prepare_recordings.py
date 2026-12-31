"""Edit original generated insect and bare-palm foley into game-ready variants."""
from pathlib import Path
import json
import numpy as np
import soundfile as sf
from scipy.signal import butter, sosfilt, find_peaks
from scipy.ndimage import gaussian_filter1d

ROOT=Path(__file__).resolve().parents[2]
SOURCE=ROOT/'assets/source/audio'
OUT=ROOT/'assets/audio'
SR=48000
report=[]

def read(path):
    x,sr=sf.read(path)
    if x.ndim>1:x=x.mean(axis=1)
    assert sr==SR
    return x

def write(name,x,loop=False):
    x=x.copy()-np.mean(x)
    if not loop:
        n=min(192,len(x)//4)
        x[:n]*=np.linspace(0,1,n)
        x[-n:]*=np.linspace(1,0,n)
    x=x/max(np.max(np.abs(x)),1e-8)*.50
    sf.write(OUT/(name+'.wav'),x,SR,subtype='PCM_16')
    report.append(dict(file=name+'.wav',seconds=len(x)/SR,peak_db=float(20*np.log10(np.max(np.abs(x)))),rms_db=float(20*np.log10(np.sqrt(np.mean(x*x))+1e-10)),loop=loop,seam_ratio=float(abs(x[-1]-x[0])/(np.max(abs(np.diff(x)))+1e-10))))

def looped(x):
    n=int(SR*.10)
    fade=np.linspace(0,1,n)
    out=x[:-n].copy()
    out[:n]=x[-n:]*(1-fade)+x[:n]*fade
    return out

mosquito=read(SOURCE/'music-12s-c5db3e81d69c.wav')
mosquito=sosfilt(butter(3,[430,7800],btype='bandpass',fs=SR,output='sos'),mosquito)
# Level the close-mic flutter without letting isolated peaks make the body inaudible.
envelope=np.sqrt(gaussian_filter1d(mosquito*mosquito,SR*.035)+1e-10)
mosquito*=np.clip(.08/(envelope+.003),.3,12)
mosquito=np.tanh(mosquito*3.2)
for i,start in enumerate([.3,3.9,7.5]):
    segment=mosquito[int(start*SR):int((start+3.8)*SR)]
    write('wingbeat' if i==0 else 'wingbeat_'+str(i+1),looped(segment),True)

claps=read(SOURCE/'music-6s-7a88e2cbaa3a.wav')
claps=sosfilt(butter(2,90,btype='highpass',fs=SR,output='sos'),claps)
envelope=gaussian_filter1d(claps*claps,SR*.005)
peaks,properties=find_peaks(envelope,height=max(envelope)*.07,distance=SR*.65,prominence=max(envelope)*.04)
selected=sorted(peaks,key=lambda i:envelope[i],reverse=True)[:4]
selected.sort()
if len(selected)<3:raise RuntimeError('Foley does not contain three isolated clap transients')
for i,peak in enumerate(selected):
    a=max(0,int(peak-SR*.008));b=min(len(claps),int(peak+SR*.36))
    write('clap_'+str(i+1),claps[a:b])

# A tiny natural wing flyby is cut from the same mosquito recording, not a sci-fi whoosh.
flyby=mosquito[int(SR*8.8):int(SR*9.03)]
flyby*=np.sin(np.linspace(0,np.pi,len(flyby)))**1.2
write('dodge',flyby)
(OUT/'qa-recorded.json').write_text(json.dumps(report,indent=2))
(SOURCE/'provenance.json').write_text(json.dumps(dict(provider='Sound',purpose='Isolated mosquito and hand-clap Foley; no music',originals=['music-12s-c5db3e81d69c.wav','music-6s-7a88e2cbaa3a.wav'],edits='Mono conversion; insect bandpass; 100ms equal-duration loop crossfades; transient-based clap slicing; peak normalization. Original WAV and continuation files preserved.',clap_transients=[round(float(i)/SR,3) for i in selected]),indent=2))
print(json.dumps(report,indent=2))
