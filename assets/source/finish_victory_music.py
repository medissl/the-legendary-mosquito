"""Gain-only engine copies; preserve the original Sound WAVs and signed continuations."""
from pathlib import Path
import numpy as np
import soundfile as sf
ROOT=Path(__file__).resolve().parents[1]
for name in ['victory_lament','victory_fanfare']:
    source=ROOT/'source/audio/victory'/(name+'.wav')
    x,sr=sf.read(source);gain=10**(-6/20)/max(float(np.max(np.abs(x))),1e-9)
    sf.write(ROOT/'audio'/(name+'.wav'),x*gain,sr,subtype='PCM_16')
    print(name,'gain dB',round(float(20*np.log10(gain)),2),'target peak -6 dBFS')
