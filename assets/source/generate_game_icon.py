"""Original supersampled game badge and native Windows resource recipe; no external art."""
from pathlib import Path
import argparse,ctypes,io,math,struct
from PIL import Image,ImageDraw,ImageFilter
ROOT=Path(__file__).resolve().parents[2];OUT=ROOT/'assets/icons';OUT.mkdir(exist_ok=True)
S=4;N=512
def points(seq):return [(int(x*S),int(y*S)) for x,y in seq]
def make():
    im=Image.new('RGBA',(N*S,N*S));d=ImageDraw.Draw(im)
    d.rounded_rectangle((6*S,6*S,506*S,506*S),radius=58*S,fill='#0D1B2A',outline='#284156',width=4*S)
    glow=Image.new('RGBA',im.size);g=ImageDraw.Draw(glow)
    for radius in range(184,0,-2):
        a=int(2+85*(1-radius/184)**1.6)
        g.ellipse(((256-radius)*S,(233-radius)*S,(256+radius)*S,(233+radius)*S),fill=(255,183,3,a))
    im=Image.alpha_composite(im,glow.filter(ImageFilter.GaussianBlur(14*S)));d=ImageDraw.Draw(im)
    # Moonlit disc provides a clean value field beneath the central dark silhouette.
    d.ellipse((151*S,126*S,361*S,336*S),fill='#DAAA48')
    d.ellipse((128*S,110*S,384*S,366*S),outline='#E63946',width=7*S)
    for a in [0,math.pi/2,math.pi,3*math.pi/2]:
        p=[(256+math.cos(a)*118,238+math.sin(a)*118),(256+math.cos(a)*143,238+math.sin(a)*143)]
        d.line(points(p),fill='#E63946',width=6*S)
    ink='#091724'
    # Four venated wings, six bent legs, two antennae and the unmistakable proboscis.
    wing=[(246,221),(188,164),(157,160),(161,187),(192,216),(242,240)]
    for side in [1,-1]:
        mirror=lambda p:[(256+(x-256)*side,y) for x,y in p]
        d.polygon(points(mirror(wing)),fill=ink)
        d.line(points(mirror([(169,172),(236,231)])),fill='#496052',width=2*S)
        for p in [[(244,221),(206,203),(180,227)],[(241,237),(193,251),(174,285)],[(246,253),(218,290),(193,322)]]:
            d.line(points(mirror(p)),fill=ink,width=7*S,joint='curve')
        d.line(points(mirror([(250,186),(232,163),(216,157)])),fill=ink,width=5*S,joint='curve')
    d.polygon(points([(245,249),(238,275),(244,309),(256,335),(267,309),(274,276),(267,249)]),fill=ink)
    for y in [275,292,308]:d.line(points([(245,y),(267,y)]),fill='#C19A46',width=3*S)
    d.ellipse((236*S,207*S,276*S,258*S),fill=ink)
    d.ellipse((237*S,176*S,275*S,211*S),fill=ink)
    d.line(points([(263,184),(304,133)]),fill=ink,width=5*S)
    d.ellipse((241*S,186*S,249*S,196*S),fill='#E63946');d.ellipse((264*S,186*S,272*S,196*S),fill='#E63946')
    # Each connected open-hand contour has four fingers plus a distinct inward thumb.
    hand=[(58,452),(31,401),(35,318),(42,248),(49,211),(60,201),(70,209),(72,280),(79,180),(89,171),(99,179),(97,274),(108,158),(120,153),(131,164),(123,274),(143,183),(154,180),(162,192),(145,299),(162,276),(179,258),(192,260),(198,272),(184,296),(169,324),(155,367),(137,404),(131,452)]
    for side in [1,-1]:
        p=[(x if side==1 else 512-x,y) for x,y in hand]
        shadow=[(x+3*side,y+8) for x,y in p]
        d.polygon(points(shadow),fill='#08131F');d.polygon(points(p),fill='#E9DBC6')
        def m(seq):return [(x if side==1 else 512-x,y) for x,y in seq]
        d.line(points(m([(68,330),(91,315),(119,321),(142,348)])),fill='#BAA58E',width=4*S,joint='curve')
        d.line(points(m([(95,357),(112,382),(117,411)])),fill='#BAA58E',width=3*S,joint='curve')
    return im.resize((512,512),Image.Resampling.LANCZOS)
def patch_exe(path):
    ico=(OUT/'game_icon.ico').read_bytes();_,kind,count=struct.unpack_from('<HHH',ico)
    if kind!=1:raise ValueError('Expected ICO')
    k=ctypes.WinDLL('kernel32',use_last_error=True)
    k.BeginUpdateResourceW.argtypes=[ctypes.c_wchar_p,ctypes.c_bool];k.BeginUpdateResourceW.restype=ctypes.c_void_p
    k.UpdateResourceW.argtypes=[ctypes.c_void_p,ctypes.c_void_p,ctypes.c_void_p,ctypes.c_ushort,ctypes.c_void_p,ctypes.c_uint]
    k.EndUpdateResourceW.argtypes=[ctypes.c_void_p,ctypes.c_bool]
    handle=k.BeginUpdateResourceW(str(Path(path).resolve()),False)
    if not handle:raise ctypes.WinError(ctypes.get_last_error())
    group=bytearray(struct.pack('<HHH',0,1,count))
    try:
        for i in range(count):
            w,h,c,res,planes,bits,length,offset=struct.unpack_from('<BBBBHHII',ico,6+i*16)
            data=ctypes.create_string_buffer(ico[offset:offset+length])
            if not k.UpdateResourceW(handle,3,i+1,1033,data,length):raise ctypes.WinError(ctypes.get_last_error())
            group+=struct.pack('<BBBBHHIH',w,h,c,res,planes,bits,length,i+1)
        data=ctypes.create_string_buffer(bytes(group))
        if not k.UpdateResourceW(handle,14,1,1033,data,len(group)):raise ctypes.WinError(ctypes.get_last_error())
    except BaseException:
        k.EndUpdateResourceW(handle,True);raise
    if not k.EndUpdateResourceW(handle,False):raise ctypes.WinError(ctypes.get_last_error())
    print('Patched native icon:',path)
if __name__=='__main__':
    parser=argparse.ArgumentParser();parser.add_argument('--patch-exe');args=parser.parse_args()
    icon=make();icon.save(OUT/'game_icon.png');icon.save(OUT/'game_icon_512.png')
    icon.resize((256,256),Image.Resampling.LANCZOS).save(OUT/'game_icon_256.png')
    icon.save(OUT/'game_icon.ico',format='ICO',sizes=[(16,16),(24,24),(32,32),(48,48),(64,64),(128,128),(256,256)])
    sheet=Image.new('RGB',(768,320),'#17232e')
    for i,size in enumerate([32,64,256]):
        tiny=icon.resize((size,size),Image.Resampling.LANCZOS);tiny.save(OUT/f'game_icon_{size}.png')
        sheet.paste(tiny.resize((256,256),Image.Resampling.NEAREST if size==32 else Image.Resampling.LANCZOS),(i*256,32),tiny.resize((256,256),Image.Resampling.NEAREST if size==32 else Image.Resampling.LANCZOS))
    sheet.save(ROOT/'evidence/icon-size-review.png')
    if args.patch_exe:patch_exe(args.patch_exe)
    print('Wrote 512/256/64/32 PNG and seven-size Windows ICO')
