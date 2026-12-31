"""Original Blender models. Run with Blender 5: --background --python this_file.
All coordinates use Blender metres, Z up. Exports are +Y-up glTF for Godot.
"""
import bpy
import math
import random
from pathlib import Path
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'assets' / 'models'
SOURCE = Path(__file__).resolve().parent
OUT.mkdir(parents=True, exist_ok=True)
random.seed(417)

def reset():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    for m in list(bpy.data.materials):
        if m.users == 0:
            bpy.data.materials.remove(m)

def mat(name, color, rough=.6, metal=0, emission=0, alpha=1):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, alpha)
    m.use_nodes = True
    n = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    n.inputs['Base Color'].default_value = (*color, alpha)
    n.inputs['Roughness'].default_value = rough
    n.inputs['Metallic'].default_value = metal
    n.inputs['Alpha'].default_value = alpha
    if emission:
        n.inputs['Emission Color'].default_value = (*color, 1)
        n.inputs['Emission Strength'].default_value = emission
    if alpha < 1:
        m.surface_render_method = 'DITHERED'
    return m

def finish(o, name, material, smooth=False):
    o.name = name
    if material:
        o.data.materials.append(material)
    if smooth:
        for p in o.data.polygons:
            p.use_smooth = True
    return o

def cube(name, loc, size, material, bevel=.015):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc)
    o = bpy.context.object
    o.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    finish(o, name, material)
    if bevel:
        b = o.modifiers.new('Soft manufactured edges', 'BEVEL')
        b.width = bevel
        b.segments = 3
        o.modifiers.new('Weighted normals', 'WEIGHTED_NORMAL')
    return o

def ellipsoid(name, loc, scale, material, segments=24, rings=16):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, radius=1, location=loc)
    o = bpy.context.object
    o.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return finish(o, name, material, True)

def cylinder(name, a, b, radius, material, vertices=16, r2=None):
    a, b = Vector(a), Vector(b)
    d = b-a
    bpy.ops.mesh.primitive_cone_add(vertices=vertices, radius1=radius, radius2=radius if r2 is None else r2, depth=d.length, location=(a+b)*.5)
    o = bpy.context.object
    o.rotation_euler = d.to_track_quat('Z','Y').to_euler()
    return finish(o, name, material, True)

def line(name, points, radius, material):
    c = bpy.data.curves.new(name, 'CURVE')
    c.dimensions = '3D'
    c.resolution_u = 12
    c.bevel_depth = radius
    c.bevel_resolution = 2
    s = c.splines.new('BEZIER')
    s.bezier_points.add(len(points)-1)
    for p, co in zip(s.bezier_points, points):
        p.co = co
        p.handle_left_type = 'AUTO'
        p.handle_right_type = 'AUTO'
    o = bpy.data.objects.new(name, c)
    bpy.context.collection.objects.link(o)
    c.materials.append(material)
    return o

def text(name, body, loc, size, material, rotation=(math.pi/2,0,0)):
    c = bpy.data.curves.new(name, 'FONT')
    c.body = body
    c.size = size
    c.extrude = .0003
    o = bpy.data.objects.new(name,c)
    bpy.context.collection.objects.link(o)
    o.location = loc
    o.rotation_euler = rotation
    c.materials.append(material)
    return o

def export(name):
    bpy.ops.object.select_all(action='SELECT')
    # Curves/text become real game geometry, preserving named editable originals in .blend.
    bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE / (name+'.blend')))
    for o in list(bpy.context.selected_objects):
        if o.type in {'CURVE','FONT'}:
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.convert(target='MESH')
    if name == 'room':
        # Apply authored edge treatment, then batch static scenery into one mesh.
        # glTF merges faces sharing a material; the .blend retains editable objects.
        for o in list(bpy.context.scene.objects):
            if o.type == 'MESH':
                bpy.context.view_layer.objects.active = o
                for modifier in list(o.modifiers):
                    bpy.ops.object.modifier_apply(modifier=modifier.name)
        bpy.ops.object.select_all(action='DESELECT')
        meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
        for o in meshes:o.select_set(True)
        bpy.context.view_layer.objects.active=meshes[0]
        bpy.ops.object.join()
        bpy.context.object.name='RoomBatched'
        dec=bpy.context.object.modifiers.new('Static game surface budget','DECIMATE')
        dec.ratio=.30
        bpy.ops.object.modifier_apply(modifier=dec.name)
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')), export_format='GLB', use_selection=True, export_apply=True, export_yup=True, export_cameras=False, export_lights=False,export_morph_normal=not name.startswith('hand_'))
    print('EXPORTED',name,len(bpy.context.scene.objects),flush=True)

def make_hand(side):
    reset()
    skin = mat('Warm skin',(.58,.285,.155),.48)
    nail = mat('Fingernails',(.72,.425,.29),.38)
    crease = mat('Palm creases',(.34,.14,.075),.78)
    cuff = mat('Sleep shirt / faded indigo',(.08,.115,.16),.93)
    seam = mat('Cuff seam',(.15,.20,.25),.88)
    pieces=[]
    # One fused organic surface: broad palm, tapered wrist, articulated fingers.
    pieces.append(ellipsoid('Palm',(0,.015,0),(.078,.103,.027),skin,32,20))
    pieces.append(ellipsoid('Heel of palm',(.012,-.055,-.003),(.06,.065,.027),skin))
    pieces.append(cylinder('Wrist',(0,-.19,-.012),(0,-.045,0),.043,skin,24,r2=.055))
    fingers=[(-.054,.086,.112,.017),(-.018,.100,.137,.018),(.019,.092,.128,.0175),(.053,.070,.104,.015)]
    for i,(x,y,length,r) in enumerate(fingers):
        lean=(x*.18)
        a=(x,y,0)
        b=(x+lean*.5,y+length*.5,-.001)
        c=(x+lean,y+length,-.008)
        pieces.extend([cylinder('Finger',a,b,r,skin,16,r2=r*.92),ellipsoid('Knuckle',b,(r*.94,r*.95,r*.94),skin),cylinder('Fingertip',b,c,r*.92,skin,16,r2=r*.7),ellipsoid('Tip',c,(r*.71,r*.83,r*.72),skin)])
        n=ellipsoid('Nail %s'%i,(c[0],c[1]-.007,c[2]+r*.64),(.010,.016,.0025),nail)
    for a,b,r in [((-.056,-.020,0),(-.095,.022,-.001),.025),((-.095,.022,-.001),(-.123,.068,-.006),.020)]:
        pieces.append(cylinder('Thumb',a,b,r,skin,20,r2=r*.8))
        pieces.append(ellipsoid('Thumb joint',b,(r*.82,r*.9,r*.8),skin))
    ellipsoid('Thumb nail',(-.124,.067,.010),(.011,.017,.0028),nail)
    bpy.ops.object.select_all(action='DESELECT')
    for o in pieces:o.select_set(True)
    bpy.context.view_layer.objects.active=pieces[0]
    bpy.ops.object.join()
    hand=bpy.context.object
    hand.name='Hand_'+side
    rem=hand.modifiers.new('Continuous sculpted skin','REMESH')
    rem.mode='VOXEL'
    rem.voxel_size=.0030
    bpy.ops.object.modifier_apply(modifier=rem.name)
    sm=hand.modifiers.new('Relax skin','SMOOTH');sm.factor=.7;sm.iterations=5
    bpy.ops.object.modifier_apply(modifier=sm.name)
    for p in hand.data.polygons:p.use_smooth=True
    # Visible shallow palm creases, on the inward (negative Z) surface.
    line('Life line',[(-.030,.060,-.024),(-.018,.022,-.027),(-.022,-.025,-.025),(-.045,-.055,-.018)],.0008,crease)
    line('Palm fold',[(-.052,.065,-.020),(0,.046,-.027),(.051,.038,-.020)],.0007,crease)
    line('Wrist fold',[(-.038,-.102,-.026),(0,-.108,-.028),(.038,-.102,-.026)],.0007,crease)
    cylinder('Pajama sleeve',(0,-.34,-.013),(0,-.16,-.013),.055,cuff,24,r2=.050)
    cylinder('Rolled cuff',(0,-.177,-.013),(0,-.148,-.013),.055,seam,24,r2=.055)
    if side=='right':
        for o in bpy.context.scene.objects:
            o.location.x *= -1
            o.scale.x *= -1
        bpy.ops.object.select_all(action='SELECT')
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        for o in bpy.context.selected_objects:
            if o.type=='MESH':
                bpy.context.view_layer.objects.active=o
                bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.mesh.normals_make_consistent(inside=False);bpy.ops.object.mode_set(mode='OBJECT')
    export('hand_'+side)

def make_mosquito():
    reset()
    body=mat('Midnight chitin',(.085,.055,.07),.28,.24)
    stripe=mat('Abdomen rings',(.63,.39,.16),.42,.15)
    eye=mat('Crimson compound eyes',(.78,.045,.025),.24,.15)
    dark=mat('Legs and antennae',(.115,.07,.08),.37)
    wing=mat('Smoky translucent wings',(.46,.67,.67),.24,.15,alpha=.46)
    vein=mat('Wing veins',(.20,.32,.33),.5)
    ellipsoid('Thorax',(0,0,0),(.045,.055,.04),body)
    abdomen=ellipsoid('Abdomen',(0,-.09,-.003),(.027,.085,.026),body)
    abdomen.rotation_euler.x=-.12
    for i in range(5):
        y=-.04-i*.025
        bpy.ops.mesh.primitive_torus_add(major_radius=.025-i*.0023,minor_radius=.003,major_segments=24,minor_segments=6,location=(0,y,-.003-i*.002))
        o=bpy.context.object;o.rotation_euler.x=math.pi/2;finish(o,'Gold abdomen ring',stripe,True)
    ellipsoid('Head',(0,.060,.009),(.033,.030,.031),body)
    for s in [-1,1]:
        ellipsoid('Eye',(s*.025,.070,.017),(.018,.021,.022),eye)
        line('Antenna',[(s*.018,.082,.031),(s*.034,.127,.061),(s*.064,.155,.071)],.002,dark)
        for i in range(3):
            start=(s*.025,.018-i*.024,-.018)
            joint=(s*(.105+i*.015),.045-i*.065,-.050)
            foot=(s*(.155+i*.026),.01-i*.095,-.13+i*.01)
            line('Leg %s %s'%(s,i),[start,joint,foot],.0025,dark)
    cylinder('Needle proboscis',(0,.077,0),(0,.195,-.025),.003,dark,12,r2=.001)
    for side in [-1,1]:
        # Wing origins are hinges for the runtime wingbeat.
        verts=[(0,0,0),(side*.09,-.01,.008),(side*.19,-.063,.012),(side*.208,-.105,.004),(side*.15,-.125,0),(side*.045,-.067,0)]
        mesh=bpy.data.meshes.new('Wing surface');mesh.from_pydata(verts,[],[(0,1,2,3,4,5)]);mesh.materials.append(wing)
        o=bpy.data.objects.new('WingLeft' if side<0 else 'WingRight',mesh);bpy.context.collection.objects.link(o);o.location=(side*.02,-.004,.026)
        for f in [.45,.72]:
            v=line('Wing vein',[(side*.02,-.004,.027),(side*.11,-.05,.035),(side*(.15+f*.045),-.10,.032)],.0008,vein)
            v.parent=o;v.matrix_parent_inverse=o.matrix_world.inverted()
    export('mosquito')

def make_room(finalize=True):
    reset()
    plaster=mat('Petrol blue walls',(.115,.205,.22),.96)
    trim=mat('Painted joinery',(.22,.31,.30),.72)
    wood=mat('Walnut desktop',(.24,.125,.064),.63)
    grain=mat('Walnut grain',(.15,.074,.040),.8)
    black=mat('Soft black',(.022,.030,.033),.52)
    metal=mat('Anodized aluminium',(.16,.19,.20),.38,.65)
    cream=mat('Warm linen',(.69,.62,.46),.93)
    clay=mat('Terracotta',(.47,.17,.075),.88)
    leaf=mat('Leaves',(.09,.24,.13),.85)
    paper=mat('Paper',(.71,.70,.57),.97)
    screen=mat('Laptop illuminated screen',(.15,.36,.40),.6,emission=.6)
    ink=mat('Screen type',(.49,.73,.65),.6,emission=.8)
    amber=mat('Warm lamp diffuser',(1,.55,.19),.5,emission=2.8)
    window=mat('Night outside',(.027,.074,.13),.95,emission=.7)
    city=mat('Distant lit windows',(.67,.55,.30),.6,emission=1.2)
    red=mat('Book rust',(.40,.115,.065),.9)
    blue=mat('Book blue',(.13,.24,.28),.9)
    # Room shell, individually laid floorboards, baseboards.
    cube('Back wall',(0,4.0,1.55),(7,.15,3.1),plaster)
    cube('Left wall',(-3.4,.6,1.55),(.15,6.8,3.1),plaster)
    cube('Right wall',(3.4,.6,1.55),(.15,6.8,3.1),plaster)
    ceiling=mat('Blue gray ceiling',(.11,.16,.17),.99)
    cube('Ceiling',(0,.6,3.16),(6.8,6.8,.12),ceiling,.005)
    for i in range(22):
        m=mat('Floorboard %02d'%i,(.15+random.random()*.025,.086+random.random()*.018,.05+random.random()*.012),.8)
        cube('Oak floor',(-3.3+i*.31,.5,-.045),(.304,7,.08),m,.004)
    for x in [-3.28,3.28]:cube('Skirting',(x,.5,.09),(.06,7,.18),trim,.008)
    cube('Rear skirting',(0,3.88,.09),(6.6,.06,.18),trim,.008)
    # Window on left of back wall, with ledge, mullions, exterior silhouettes and blinds.
    cube('Window recess',(-1.52,3.895,1.88),(1.95,.08,1.75),black,.005)
    cube('Night sky',(-1.52,3.83,1.88),(1.78,.018,1.56),window,.002)
    for x in [-2.48,-.56,-1.52]:cube('Window vertical frame',(x,3.77,1.88),(.055,.11,1.77),trim,.006)
    for z in [1.01,1.88,2.75]:cube('Window horizontal frame',(-1.52,3.77,z),(1.98,.11,.055),trim,.006)
    cube('Window sill',(-1.52,3.66,.99),(2.15,.35,.08),cream,.01)
    for i in range(11):
        x=-2.38+i*.16
        h=random.uniform(.15,.57)
        cube('Distant building',(x,3.80,1.12+h/2),(.14,.018,h),black,.001)
        for j in range(3):
            if random.random()<.5:cube('City window',(x,3.783,1.16+j*.10),(.024,.003,.035),city,.001)
    cube('Blind valance',(-1.52,3.68,2.81),(2.1,.14,.1),cream)
    for i in range(5):cube('Blind slat',(-1.52,3.65,2.68-i*.055),(1.91,.11,.032),cream,.004)
    line('Blind cord',[(-.62,3.64,2.75),(-.62,3.64,1.95),(-.60,3.64,1.89)],.004,cream)
    # Desk is the scene's main stage.
    cube('Solid walnut desk',(0,1.66,.78),(2.8,1.12,.085),wood,.035)
    for x in [-1.25,1.25]:
        for y in [1.22,2.08]:cube('Desk leg',(x,y,.37),(.085,.085,.74),black,.012)
    for i in range(20):
        y=1.14+i*.053
        pts=[(-1.30,y,.824),(-.55,y+random.uniform(-.007,.007),.824),(.35,y+random.uniform(-.009,.009),.824),(1.30,y,.824)]
        line('Long walnut grain',pts,.0008,grain)
    cube('Desk mat',(.05,1.43,.830),(1.25,.56,.008),blue,.025)
    # Open laptop: keys, trackpad, bevelled body, tilted lid, emissive code lines.
    cube('Laptop base',(.0,1.69,.853),(.69,.46,.030),metal,.015)
    cube('Keyboard well',(0,1.78,.871),(.62,.22,.006),black,.005)
    for row in range(4):
        for col in range(12):cube('Key',(col*.048-.265,1.70+row*.049,.878),(.040,.038,.006),trim,.003)
    cube('Trackpad',(0,1.53,.873),(.22,.105,.003),metal,.007)
    # Lid tilted back 13 degrees about its bottom edge.
    lid=bpy.data.objects.new('Laptop lid hinge',None);bpy.context.collection.objects.link(lid);lid.location=(0,1.915,.868);lid.rotation_euler.x=math.radians(-13)
    def lidpart(o):
        o.parent=lid
    lidpart(cube('Display shell',(0,0,.225),(.70,.025,.45),metal,.014))
    lidpart(cube('Display glass',(0,-.017,.225),(.642,.006,.386),screen,.006))
    lidpart(text('Laptop document title','DO NOT DISTURB',(-.26,-.022,.352),.028,ink))
    for row in range(9):
        w=random.uniform(.12,.41)
        lidpart(cube('Code line',(-.245+w/2,-.023,.29-row*.023),(w,.002,.004),ink,.001))
    lidpart(ellipsoid('Webcam',(0,-.017,.429),(.003,.002,.003),black))
    # Lamp: heavy base, two hinged arms, domed shade and bulb.
    cylinder('Lamp base',(-1.0,1.87,.825),(-1.0,1.87,.85),.15,black,32)
    cylinder('Lamp lower arm',(-1.0,1.87,.85),(-1.12,1.91,1.28),.014,metal)
    cylinder('Lamp upper arm',(-1.12,1.91,1.28),(-.84,1.84,1.56),.014,metal)
    for p in [(-1,1.87,.86),(-1.12,1.91,1.28),(-.84,1.84,1.56)]:ellipsoid('Lamp hinge',p,(.029,.029,.029),black)
    cylinder('Lamp shade',(-.84,1.84,1.46),(-.84,1.84,1.61),.15,black,32,r2=.065)
    cylinder('Lamp diffuser',(-.84,1.84,1.452),(-.84,1.84,1.457),.132,amber,32)
    # Cup, spoon, notebook, pencil and sticky note.
    cylinder('Ceramic mug',(.84,1.48,.83),(.84,1.48,1.0),.075,cream,32,r2=.081)
    cylinder('Coffee',(.84,1.48,1.002),(.84,1.48,1.004),.069,grain,32)
    bpy.ops.mesh.primitive_torus_add(major_radius=.065,minor_radius=.012,major_segments=24,minor_segments=8,location=(.93,1.48,.919),rotation=(math.pi/2,0,0));finish(bpy.context.object,'Mug handle',cream,True)
    cube('Notebook',(-.86,1.28,.842),(.34,.42,.025),red,.008)
    cube('Notebook pages',(-.86,1.278,.848),(.325,.399,.014),paper,.002)
    cube('Notebook cover',(-.86,1.28,.859),(.34,.42,.004),red,.003)
    cylinder('Pencil',(-1.04,1.10,.87),(-.77,1.33,.87),.005,clay,8)
    note=mat('Sticky note ochre',(.77,.51,.12),.97)
    cube('Sticky note',(.48,1.16,.836),(.16,.14,.002),note,.003)
    text('Sticky reminder','SLEEP.',(.414,1.13,.838),.026,black,(0,0,0))
    # Plant and books on a floating shelf to the right, framed print.
    cube('Floating shelf',(1.62,3.65,1.64),(1.5,.40,.065),wood,.012)
    for i,m in enumerate([red,cream,blue,clay]):
        h=.28+i*.035
        cube('Book spine',(1.08+i*.105,3.64,1.68+h/2),(.085,.22,h),m,.004)
        for z in [1.74,1.76]:cube('Book title rule',(1.08+i*.105,3.524,z),(.05,.002,.003),paper,.001)
    cylinder('Plant pot',(1.96,3.61,1.675),(1.96,3.61,1.91),.10,clay,24,r2=.14)
    for i in range(8):
        angle=i*2.4
        end=(1.96+math.cos(angle)*.22,3.61+math.sin(angle)*.14,2.02+random.random()*.25)
        line('Plant stem',[(1.96,3.61,1.86),end],.005,leaf)
        o=ellipsoid('Plant leaf',end,(.055,.025,.13),leaf);o.rotation_euler=(.3*math.sin(angle),.8*math.cos(angle),angle)
    cube('Print frame',(.35,3.86,2.34),(.80,.045,1.02),wood,.012)
    cube('Print paper',(.35,3.829,2.34),(.71,.008,.93),paper,.002)
    sunmat=mat('Print burnt orange',(.65,.23,.09),.9)
    # Authored abstract travel print: setting sun and layered hills.
    ellipsoid('Print sun',(.44,3.817,2.49),(.17,.002,.17),sunmat)
    for i,m in enumerate([blue,trim,leaf]):
        o=ellipsoid('Print landscape',(.28+i*.08,3.81-i*.002,2.08+i*.07),(.33,.002,.12),m)
    text('Print caption','STAY IN.',(.10,3.804,1.97),.059,black)
    # Low cabinet and upholstered lounge chair on right side.
    cube('Side cabinet',(2.5,2.15,.48),(.70,.74,.91),wood,.025)
    for z in [.29,.58,.87]:
        cube('Drawer',(2.5,1.768,z),(.63,.028,.25),wood,.012)
        cylinder('Drawer pull',(2.43,1.738,z),(2.57,1.738,z),.009,metal)
    cylinder('Speaker',(2.50,2.1,.94),(2.50,2.1,1.16),.095,black,24)
    for x in [-2.40,-1.75]:
        for y in [.5,1.15]:cube('Chair foot',(x,y,.20),(.06,.06,.40),wood,.012)
    cube('Chair seat',(-2.08,.83,.47),(.95,.90,.18),blue,.09)
    o=cube('Chair back',(-2.08,1.22,.95),(.95,.20,.98),blue,.09);o.rotation_euler.x=-.12
    for x in [-2.57,-1.59]:cube('Chair arm',(x,.82,.71),(.13,.88,.16),wood,.05)
    o=cube('Linen cushion',(-2.02,1.05,.83),(.50,.16,.42),cream,.065);o.rotation_euler.y=.14
    # Quiet room details: radiator and wall socket.
    for i in range(11):cube('Radiator fin',(-2.24+i*.14,3.77,.48),(.095,.13,.59),cream,.018)
    cube('Wall outlet',(1.50,3.89,.35),(.14,.02,.16),cream,.008)
    line('Laptop power cable',[(.35,1.84,.85),(.72,2.0,.82),(1.43,2.18,.65),(1.5,3.8,.34)],.008,black)
    if finalize:export('room')

if __name__ == '__main__':
    import sys
    only=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    if not only or 'hands' in only:
        make_hand('left')
        make_hand('right')
    if not only or 'mosquito' in only:make_mosquito()
    if not only or 'room' in only:make_room()
    print('ALL MODELS READY',flush=True)
