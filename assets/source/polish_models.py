"""Second art pass: anatomy, craftsmanship, furnished room, actual exterior geometry.
The user approved mosquito.glb: this script deliberately never opens or exports it.
"""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from generate_models import *
import bmesh
import shutil
import hashlib

for asset in ['hand_left','hand_right','room']:
    old=SOURCE/(asset+'.blend')
    backup=SOURCE/'archive'/(asset+'_v1.blend')
    if old.exists() and not backup.exists():
        backup.parent.mkdir(exist_ok=True)
        shutil.copy2(old,backup)

def loft(name, sections, material, sides=24):
    """Rounded superellipse sections, a continuous quad anatomical surface."""
    verts=[]
    for cx,cy,cz,w,d in sections:
        for i in range(sides):
            a=i*math.tau/sides
            # Softer square-like finger cross-section, rounded ends.
            xx=math.copysign(abs(math.cos(a))**.77,math.cos(a))
            zz=math.copysign(abs(math.sin(a))**.83,math.sin(a))
            verts.append((cx+w*xx,cy,cz+d*zz))
    faces=[]
    for j in range(len(sections)-1):
        for i in range(sides):
            a=j*sides+i;b=j*sides+(i+1)%sides
            faces.append((a,b,b+sides,a+sides))
    faces.extend([tuple(range(sides-1,-1,-1)),tuple((len(sections)-1)*sides+i for i in range(sides))])
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(verts,[],faces);mesh.update()
    o=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(o)
    return finish(o,name,material,True)

def create_hand(side):
    reset()
    skin=mat('Skin / satin warm undertone',(.57,.32,.225),.58)
    nail=mat('Natural nail / translucent rose',(.56,.355,.295),.36)
    tipmat=mat('Nail free edge',(.69,.54,.43),.5)
    crease=mat('Skin folds / soft',(.37,.195,.135),.76)
    cloth=mat('Cotton night shirt',(.055,.095,.12),.94)
    stitch=mat('Cuff topstitch',(.105,.16,.18),.90)
    pieces=[]
    sections=[(0,-.210,-.003,.034,.025),(0,-.155,-.002,.037,.024),(0,-.115,0,.043,.025),
        (.003,-.075,.001,.052,.025),(.005,-.035,.002,.064,.025),(0,.015,.003,.071,.023),
        (-.002,.050,.003,.070,.020),(-.004,.078,.002,.065,.012),(-.004,.096,.001,.060,.005)]
    pieces.append(loft('Palm and tapered wrist',sections,skin,32))
    pieces.append(ellipsoid('Thenar eminence',(-.037,-.011,-.016),(.033,.050,.021),skin,32,20))
    pieces.append(ellipsoid('Hypothenar pad',(.043,-.016,-.012),(.024,.048,.018),skin,24,16))
    fingers=[(-.053,.064,.109,.0148,-.10),(-.018,.080,.125,.016,-.025),(.018,.076,.117,.0151,.045),(.049,.058,.092,.0125,.14)]
    for idx,(px,py,length,width,splay) in enumerate(fingers):
        sec=[]
        for t,w in [(0,1.30),(.13,1.12),(.38,.97),(.49,1.02),(.57,.94),(.72,.85),(.79,.87),(.91,.78),(.97,.58),(1.0,.16)]:
            z=.001-.018*t*t
            sec.append((px+splay*length*t,py+length*t,z,width*w,width*.84*w))
        pieces.append(loft('Finger %d'%idx,sec,skin,20))
        # Dorsal metacarpal tendons subtly follow anatomy rather than exposed tubes.
        c=(px+splay*length*.895,py+length*.895,.001-.018*.895**2)
        loft('Natural nail %d'%idx,[(c[0],c[1]-.012,c[2]+width*.79,width*.48,.0005),
            (c[0],c[1]-.009,c[2]+width*.84,width*.67,.0010),
            (c[0],c[1]+.008,c[2]+width*.78,width*.64,.0010),
            (c[0],c[1]+.012,c[2]+width*.74,width*.30,.0005)],nail,16)
        pieces.append(ellipsoid('Subtle metacarpal',(px*.79,.011,.022),(.008,.040,.0026),skin))
        for t in [.44,.76]:
            yy=py+length*t
            xx=px+splay*length*t
            zz=.001-.018*t*t-width*.85
            line('Finger joint crease',[(xx-width*.65,yy+.001,zz+.001),(xx,yy,zz),(xx+width*.62,yy+.002,zz+.001)],.00035,crease)
    # Thumb saddle, opposition, broad proximal phalanx, and smaller distal phalanx.
    thumb=[(-.054,-.023,-.001,.022,.019),(-.075,-.004,-.004,.023,.019),(-.092,.020,-.007,.020,.017),
        (-.102,.040,-.010,.0175,.015),(-.109,.061,-.013,.016,.013),(-.112,.075,-.015,.012,.011),(-.112,.081,-.015,.002,.003)]
    pieces.append(loft('Opposed thumb',thumb,skin,24))
    ellipsoid('Thumb nail',(-.112,.067,-.001),(.010,.0115,.0017),nail,24,12)
    bpy.ops.object.select_all(action='DESELECT')
    for o in pieces:o.select_set(True)
    bpy.context.view_layer.objects.active=pieces[0]
    bpy.ops.object.join();hand=bpy.context.object;hand.name='SculptedHand'
    r=hand.modifiers.new('Sculpt union','REMESH');r.mode='VOXEL';r.voxel_size=.00165
    bpy.ops.object.modifier_apply(modifier=r.name)
    s=hand.modifiers.new('Anatomy relaxation','SMOOTH');s.factor=.58;s.iterations=7
    bpy.ops.object.modifier_apply(modifier=s.name)
    dec=hand.modifiers.new('Game topology','DECIMATE');dec.ratio=.44
    bpy.ops.object.modifier_apply(modifier=dec.name)
    # Anatomical palm creases are extremely shallow, never dark marker lines.
    line('Thenar crease',[(-.028,.056,-.023),(-.014,.025,-.027),(-.016,-.017,-.027),(-.034,-.053,-.024)],.00038,crease)
    line('Distal palm crease',[(-.052,.057,-.015),(-.023,.044,-.022),(.012,.041,-.021),(.050,.033,-.016)],.00035,crease)
    line('Proximal palm crease',[(.052,.006,-.020),(.022,-.005,-.025),(-.009,-.032,-.025)],.00032,crease)
    for y0 in [-.115,-.123]:
        line('Wrist flexion crease',[(-.033,y0,-.019),(0,y0-.002,-.024),(.034,y0,-.019)],.00035,crease)
    # Tapered cloth sleeve and a properly inset double-stitched cuff.
    loft('Cotton sleeve',[(0,-.42,-.002,.058,.041),(0,-.31,-.002,.048,.036),(0,-.185,-.003,.043,.030)],cloth,32)
    loft('Folded cuff',[(0,-.207,-.003,.046,.033),(0,-.184,-.003,.044,.032),(0,-.176,-.003,.043,.030)],cloth,32)
    for yy in [-.201,-.181]:
        pts=[]
        for i in range(33):
            a=i*math.tau/32;pts.append((math.cos(a)*.045,yy,math.sin(a)*.033-.003))
        line('Cuff stitched hem',pts,.0005,stitch)
    # Join skin, nails and fold lines for shared morphs; keep fabric separate.
    bpy.ops.object.select_all(action='DESELECT')
    for o in bpy.context.scene.objects:
        if o.name not in ['Cotton sleeve','Folded cuff'] and not o.name.startswith('Cuff stitched'):o.select_set(True)
    bpy.context.view_layer.objects.active=hand
    bpy.ops.object.convert(target='MESH')
    bpy.ops.object.join();hand=bpy.context.object;hand.name='SculptedHand'
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    hand.shape_key_add(name='Basis')
    cup=hand.shape_key_add(name='NaturalCup')
    for v in cup.data:
        t=max(0,min(1,(v.co.y-.065)/.14))
        v.co.z-=.026*t*t
        v.co.y-=.008*t*t
    if side=='right':
        for o in bpy.context.scene.objects:
            if o.type=='MESH':
                # Geometry reflection including morphs; repair winding without applying keys.
                if o.data.shape_keys:
                    for key in o.data.shape_keys.key_blocks:
                        for v in key.data:v.co.x*=-1
                else:
                    for v in o.data.vertices:v.co.x*=-1
                o.location.x*=-1
                bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.reverse_faces(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free()
            else:
                o.location.x*=-1;o.scale.x*=-1
    export('hand_'+side)

def curtain(name,x):
    material=bpy.data.materials.get('Warm linen')
    verts=[];faces=[]
    for j in range(19):
        z=.77+j*.12
        for i in range(29):
            u=i/28
            xx=x+(u-.5)*.42+(z-1.8)*.018
            yy=3.56+math.sin(u*math.tau*5)*.035
            verts.append((xx,yy,z))
    for j in range(18):
        for i in range(28):
            a=j*29+i;faces.append((a,a+1,a+30,a+29))
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(verts,[],faces)
    o=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(o);finish(o,name,material,True)
    sol=o.modifiers.new('Cloth thickness','SOLIDIFY');sol.thickness=.003

def room_polish():
    make_room(False)
    for o in list(bpy.context.scene.objects):
        if o.name in ['Back wall','Night sky','Window recess'] or o.name.startswith('Distant building') or o.name.startswith('City window'):
            bpy.data.objects.remove(o,do_unlink=True)
    wall=bpy.data.materials['Petrol blue walls'];trim=bpy.data.materials['Painted joinery'];wood=bpy.data.materials['Walnut desktop'];black=bpy.data.materials['Soft black'];metal=bpy.data.materials['Anodized aluminium'];linen=bpy.data.materials['Warm linen']
    # Real opening, not an image stuck to a solid wall.
    cube('Back wall left',(-2.98,4.0,1.55),(.84,.15,3.1),wall,.005)
    cube('Back wall right',(1.45,4.0,1.55),(4.02,.15,3.1),wall,.005)
    cube('Under window',(-1.52,4.0,.49),(1.95,.15,.98),wall,.005)
    cube('Window lintel',(-1.52,4.0,2.95),(1.95,.15,.39),wall,.005)
    for x0 in [-2.67,-.38]:curtain('Linen curtain',x0)
    cylinder('Curtain pole',(-2.95,3.55,2.92),(-.11,3.55,2.92),.012,black,20)
    for x0 in [-2.95,-.11]:ellipsoid('Curtain finial',(x0,3.55,2.92),(.025,.025,.025),metal)
    # Joinery details: drawer apron, brass pulls, inset trim and panel seams.
    brass=mat('Brushed old brass',(.36,.25,.105),.37,.72)
    cube('Desk apron',(0,1.83,.65),(2.57,.69,.16),wood,.018)
    cube('Desk centre drawer',(0,1.477,.67),(.66,.022,.10),wood,.008)
    cylinder('Desk drawer pull',(-.08,1.454,.67),(.08,1.454,.67),.006,brass,16)
    for x0 in [-1.25,1.25]:
        cylinder('Adjustable desk foot',(x0,1.22,.005),(x0,1.22,.028),.055,black,20)
        cube('Desk side brace',(x0,1.65,.20),(.045,.88,.045),black,.008)
    # Chair has upholstery seams and lower cushion volume.
    upholstery=bpy.data.materials['Book blue']
    pipe=mat('Upholstery piping',(.07,.15,.17),.96)
    for x0 in [-2.43,-1.73]:
        line('Seat welt',[(x0,.44,.52),(x0,1.10,.52),(x0,1.24,.56)],.004,pipe)
    line('Backrest centre seam',[(-2.08,1.103,.66),(-2.08,1.143,1.0),(-2.08,1.183,1.33)],.0018,pipe)
    # Textured low-pile rug grounds the furniture, with real woven edge geometry.
    rug=mat('Rug / woven slate',(.13,.19,.20),.98)
    edge=mat('Rug bound edge',(.20,.26,.25),.97)
    cube('Woven rug',(-.15,.23,.009),(3.75,2.6,.015),rug,.015)
    for x0 in [-2.01,1.71]:cube('Rug selvage',(x0,.23,.020),(.025,2.57,.003),edge,.003)
    # Hollow ceramic rim catches highlights instead of reading as a solid cylinder.
    ceramic=bpy.data.materials['Warm linen']
    bpy.ops.mesh.primitive_torus_add(major_radius=.075,minor_radius=.0055,major_segments=40,minor_segments=10,location=(.84,1.48,1.002));finish(bpy.context.object,'Glazed mug rim',ceramic,True)
    # Page blocks and book bands, desk phone, charging wire and a coaster.
    paper=bpy.data.materials['Paper']
    for i in range(4):
        cube('Book page block',(1.08+i*.105,3.64,1.85+i*.015),(.067,.202,.26+i*.03),paper,.002)
    phone=cube('Sleeping phone',(.50,1.83,.844),(.095,.19,.014),black,.009);phone.rotation_euler.z=-.17
    cube('Phone glass',(.50,1.83,.852),(.081,.174,.0015),metal,.007)
    cylinder('Cork coaster',(.84,1.48,.826),(.84,1.48,.831),.11,bpy.data.materials['Terracotta'],40)
    line('Charging cable',[(.50,1.94,.84),(.72,2.04,.835),(.90,2.17,.82),(1.08,2.2,.67)],.0035,black)
    # Outside: multi-layer city blocks, inset windows, balconies, roof details and wet street.
    asphalt=mat('Rain dark pavement',(.028,.044,.055),.30,.12)
    cube('Street below',(-.4,13,-3.8),(36,35,.15),asphalt,.01)
    facade=[mat('City facade %d'%i,(.055+i*.012,.09+i*.013,.125+i*.012),.9) for i in range(4)]
    lit=[mat('Apartment lamp %d'%i,c,.6,emission=e) for i,(c,e) in enumerate([((.91,.51,.22),2.0),((.33,.56,.65),.9),((.69,.63,.39),1.3),((.10,.16,.21),.2)])]
    sill=mat('City concrete sill',(.11,.16,.19),.8)
    random.seed(825)
    buildings=[(-5,10.5,3.1,3.2,9.8),(-1.2,12,3.4,2.8,8.1),(3,14.5,4.3,3.2,12.4),(-7.8,19,4.0,4.0,14.5),(0,23,4.0,3.0,16),(7.0,25,4.8,3.0,18)]
    for bi,(xx,yy,w,d,h) in enumerate(buildings):
        cube('City building',(xx,yy,-3.7+h/2),(w,d,h),facade[bi%4],.04)
        cube('Roof parapet',(xx,yy,-3.7+h+.06),(w+.14,d+.14,.16),sill,.015)
        front=yy-d/2-.02
        for floor in range(int(h/.85)):
            z=-3.0+floor*.83
            for col in range(int(w/.72)):
                wx=xx-w/2+.39+col*.71
                m=random.choices(lit,weights=[.22,.13,.12,.53])[0]
                cube('Recessed city window',(wx,front,z),(.38,.025,.43),black,.003)
                cube('Lit apartment',(wx,front-.017,z),(.31,.008,.36),m,.002)
                if bi<3:
                    cube('Window lintel detail',(wx,front-.036,z+.24),(.45,.07,.04),sill,.002)
                    cube('City window sill',(wx,front-.066,z-.24),(.46,.12,.035),sill,.003)
                    if random.random()<.24:
                        cube('Air conditioning unit',(wx+.20,front-.14,z-.11),(.22,.22,.15),sill,.009)
        if bi<3:
            cylinder('Roof tank',(xx+.3,yy,-3.7+h+.12),(xx+.3,yy,-3.7+h+.8),.34,metal,20)
            cylinder('Rooftop antenna',(xx-.5,yy,-3.7+h+.1),(xx-.5,yy,-3.7+h+1.1),.011,metal,10)
            cylinder('Antenna crossbar',(xx-.85,yy,-3.7+h+.9),(xx-.15,yy,-3.7+h+.9),.008,metal,10)
    # Near balcony establishes parallax, depth and the scale of the city outside.
    for x0 in [-2.38,-1.90,-1.42,-.94,-.56]:
        cylinder('Balcony upright',(x0,4.65,.65),(x0,4.65,1.23),.009,metal,12)
    cylinder('Wet balcony rail',(-2.55,4.65,1.23),(-.40,4.65,1.23),.018,metal,20)
    # Roughness and material edge details are assigned by Godot from authored PBR maps.
    export('room')

only=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
if not only or 'hands' in only:
    create_hand('left');create_hand('right')
if not only or 'room' in only:room_polish()
print('APPROVED MOSQUITO HASH',hashlib.sha256((OUT/'mosquito.glb').read_bytes()).hexdigest())
