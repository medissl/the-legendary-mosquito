"""Original anatomical skin/nail material maps; no source photographs are embedded."""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
import json

OUT=Path(__file__).resolve().parents[1]/'textures'
OUT.mkdir(exist_ok=True)
rng=np.random.default_rng(80419)
N=1024
v,u=np.mgrid[0:N,0:N]/(N-1)
dorsal=u<.5
px=(np.where(dorsal,u*2,(u-.5)*2))*.24-.13
py=v*.35-.13

def noise(sigma):
    x=gaussian_filter(rng.normal(0,1,(N,N)),sigma,mode='reflect')
    return x/(x.std()+1e-9)

def write_maps(prefix,color,height,rough,strength):
    # Blender/glTF UV v grows upward; PNG scanlines grow downward.
    Image.fromarray(np.uint8(np.flipud(np.clip(color,0,1))*255),'RGB').save(OUT/(prefix+'_color.png'))
    dx=np.gradient(height,axis=1)*strength
    dy=np.gradient(height,axis=0)*strength
    normal=np.stack([-dx,-dy,np.ones_like(dx)],axis=-1)
    normal/=np.linalg.norm(normal,axis=-1,keepdims=True)
    Image.fromarray(np.uint8(np.flipud(normal*.5+.5)*255),'RGB').save(OUT/(prefix+'_normal.png'))
    Image.fromarray(np.uint8(np.flipud(np.clip(rough,0,1))*255),'L').save(OUT/(prefix+'_rough.png'))

large=noise(20)
medium=noise(6)
pores=noise(.75)
color=np.zeros((N,N,3))+np.array([.64,.421,.315])
color+=large[...,None]*np.array([.014,.010,.009])
color+=medium[...,None]*np.array([.006,.004,.003])
palm=(~dorsal).astype(float)
color+=palm[...,None]*np.array([.039,.022,.015])
height=pores*.14+noise(2.2)*.035
folds=np.zeros((N,N))
fingers=[(-.049,.064,.108,.0148,-.065),(-.015,.075,.122,.0156,-.01),(.019,.069,.115,.0147,.04),(.047,.049,.088,.0121,.13)]
fingers=[(xx*.85,yy,ll,rr*.85,ss*.85) for xx,yy,ll,rr,ss in fingers]
for x0,y0,length,r,splay in fingers:
    for t in [.37,.69]:
        center_x=x0+splay*length*t
        offset=(px-center_x)/r
        for shift,depth in [(0,.63),(-.0016,.22),(.0016,.19)]:
            yy=y0+length*t+.0015*offset*offset+shift
            line=np.exp(-((py-yy)/.00095)**2)*np.exp(-(offset/0.84)**6)
            folds+=line*depth
        warm=np.exp(-((py-(y0+length*t))/.0065)**2-((px-center_x)/(r*1.1))**2)
        color+=warm[...,None]*np.array([.014,-.003,-.003])
    tip=np.exp(-((py-(y0+length*.87))/.011)**2-((px-(x0+splay*length*.87))/r)**2)
    color+=tip[...,None]*np.array([.020,.002,.001])

# Palm flexion creases curve through the pads; secondary lines are quieter.
for center,width,tilt in [(-.006,.0011,.32),(.031,.00085,-.12),(-.080,.0006,.03),(-.086,.0005,.02)]:
    yy=center+tilt*px+.6*px*px
    groove=np.exp(-((py-yy)/width)**2)*np.exp(-(px/.055)**6)*palm
    folds+=groove*.44
thenar_curve=-.017-.028*np.cos((py+.018)*26)
thenar=np.exp(-((px-thenar_curve)/.0009)**2)*np.exp(-((py+.008)/.055)**6)*palm
folds+=thenar*.40
height-=folds*.55
color-=folds[...,None]*np.array([.032,.025,.019])

# Very restrained dorsal vascular tint. It must not look like blue drawn-on lines.
veins=np.exp(-((px-(.014+.004*np.sin(py*52)))/.0015)**2)*np.exp(-((py+.035)/.065)**4)*dorsal
color+=veins[...,None]*np.array([-.006,.001,.003])
rough=.62+np.tanh(pores)*.035+large*.012+folds*.025
write_maps('hand_skin',color,height,rough,1.3)

# Nail UVs run cuticle (v=0) to free edge (v=1), with a restrained pink bed.
v,u=np.mgrid[0:512,0:512]/511
edge=np.clip((v-(.925-.035*(2*u-1)**2))/.025,0,1)
lunula=np.exp(-((v-.11)/.065)**2)*np.exp(-((u-.5)/.34)**4)*.22
bed=np.zeros((512,512,3))+np.array([.655,.435,.398])
bed+=np.exp(-((u-.5)/.45)**2)[...,None]*np.array([.015,.012,.010])
bed+=lunula[...,None]*np.array([.13,.14,.13])
cream=np.array([.79,.735,.635])
color=bed*(1-edge[...,None])+cream*edge[...,None]
ridges=np.sin(u*2*np.pi*37)*.018+np.sin(u*2*np.pi*61+v*.4)*.008
height=ridges+np.random.default_rng(17).normal(0,.002,(512,512))
rough=.34+edge*.12+np.abs(u-.5)*.07+np.sin(u*2*np.pi*31)*.009
write_maps('hand_nail',color,height,rough,.8)
(OUT/'hand-material-provenance.json').write_text(json.dumps({'source':'Original deterministic texture recipes, no copied photos','skin':['Pore microrelief','Capillary warmth','Variable roughness','PIP/DIP flexion folds','Palmar creases','Subtle dorsal vascular tint'],'nail':['Pink nail bed','Subtle lunula','Narrow keratin free edge','Longitudinal micro-ridges'],'seed':80419},indent=2))
print('Wrote anatomical skin atlas and nail PBR maps')
