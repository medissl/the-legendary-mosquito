"""Original seamless PBR micro-surfaces. Fixed seeds; no downloaded imagery."""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

OUT=Path(__file__).resolve().parents[1]/'textures'
OUT.mkdir(exist_ok=True)
N=512
y,x=np.mgrid[0:N,0:N]/N
rng=np.random.default_rng(471)

def noise(scale):
    a=rng.normal(0,1,(N,N))
    a=gaussian_filter(a,scale,mode='wrap')
    return a/(np.std(a)+1e-8)

def save(name,base,height,rough,strength):
    if base is not None:
        Image.fromarray(np.uint8(np.clip(base,0,1)*255),'RGB').save(OUT/(name+'_color.png'))
    dx=(np.roll(height,-1,axis=1)-np.roll(height,1,axis=1))*strength
    dy=(np.roll(height,-1,axis=0)-np.roll(height,1,axis=0))*strength
    normal=np.stack([-dx,dy,np.ones_like(dx)],axis=-1)
    normal/=np.linalg.norm(normal,axis=-1,keepdims=True)
    Image.fromarray(np.uint8((normal*.5+.5)*255),'RGB').save(OUT/(name+'_normal.png'))
    Image.fromarray(np.uint8(np.clip(rough,0,1)*255),'L').save(OUT/(name+'_rough.png'))

fibres=np.sin(y*2*np.pi*70+noise(18)*1.1+np.sin(x*2*np.pi)*1.7)
grain=.6*fibres+.3*noise(1.5)+.5*noise(7)
grain=np.tanh(grain)
wood=np.stack([.37+.05*grain,.225+.038*grain,.13+.025*grain],axis=-1)
save('walnut',wood,grain,.54+grain*.08,1.8)

weave=np.sin(x*2*np.pi*128)*np.sin(y*2*np.pi*128)
cloth=.4*weave+.12*noise(.4)
save('linen',None,cloth,.89+cloth*.08,.8)

plaster=.2*noise(.7)+.25*noise(6)+.2*noise(24)
save('plaster',None,plaster,.90+plaster*.06,1.1)

pores=noise(.8)
skin=.23*pores+.12*noise(3)
color=np.stack([.69+noise(16)*.010,.43+noise(16)*.011,.31+noise(16)*.008],axis=-1)
save('skin',color,skin,.58+np.tanh(pores)*.07,.24)

paper=noise(.5)*.1+noise(6)*.05
save('paper',None,paper,.92+paper*.04,.4)

leather=np.maximum(noise(2.1),-.2)+noise(.4)*.2
save('leather',None,leather,.68+leather*.04,.7)
print('PBR textures:',len(list(OUT.glob('*.png'))))
