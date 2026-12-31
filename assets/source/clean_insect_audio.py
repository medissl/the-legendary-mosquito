"""Voice-free physical wing textures; replaces the rejected generated insect bank.
No recordings or vocal formants. Thin high-frequency wing periodicity plus filtered air.
"""
from pathlib import Path
import numpy as np
import soundfile as sf
from scipy.signal import butter,sosfilt
import json
OUT=Path(__file__).resolve().parents[1]/'audio'
SR=48000
reports=[]
for i,base in enumerate([688.,724.,706.]):
    rng=np.random.default_rng(734+i)
    duration=8
    t=np.arange(SR*duration)/SR
    phase=2*np.pi*base*t+(.045*np.sin(2*np.pi*5*t)+.025*np.sin(2*np.pi*11*t))
    # A single thin whine dominates; a strong harmonic stack was the rejected motor sound.
    tone=np.sin(phase)+.075*np.sin(2*phase+.2)+.028*np.sin(3*phase+.3)
    flutter=.74+.07*np.sin(2*np.pi*23*t)+.04*np.sin(2*np.pi*37*t)
    air=sosfilt(butter(3,[2800,7200],fs=SR,btype='bandpass',output='sos'),rng.normal(0,1,len(t)))
    x=(tone*.23+air*.055)*flutter
    n=int(SR*.08);fade=np.linspace(0,1,n)
    y=x[:-n].copy();y[:n]=x[-n:]*(1-fade)+x[:n]*fade
    y-=y.mean();y=y/max(abs(y))*.28
    name='wingbeat' if i==0 else 'wingbeat_'+str(i+1)
    sf.write(OUT/(name+'.wav'),y,SR,subtype='PCM_16')
    reports.append(dict(file=name+'.wav',source='Seeded procedural wing tone and filtered air; no voice source',seconds=len(y)/SR,peak_db=float(20*np.log10(max(abs(y)))),rms_db=float(20*np.log10(np.sqrt(np.mean(y*y)))),seam_ratio=float(abs(y[-1]-y[0])/max(abs(np.diff(y))))))
(OUT/'qa-clean-wingbeat.json').write_text(json.dumps(reports,indent=2))
print(json.dumps(reports,indent=2))
