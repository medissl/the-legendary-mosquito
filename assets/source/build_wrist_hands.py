"""Wrist-up hand asset: seated nails and intact anatomical surfaces.
Run through Blender 5 in background mode. No paid or remote model generator is used.
"""
import sys,math,json,random
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
import bpy,bmesh,numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from generate_models import reset,mat,finish,line,export,SOURCE,OUT
from hand_sdf import sculpt_field,surface_mesh,THUMB_POINTS,FINGER_T,finger_profile

FINGERS=[(-.049,.064,.108,.0148,-.065),(-.015,.075,.122,.0156,-.01),(.019,.069,.115,.0147,.04),(.047,.049,.088,.0121,.13)]
FINGERS=[(x*.85,y,length,r*.85,splay*.85) for x,y,length,r,splay in FINGERS]
random.seed(80419)
field,nail_info=sculpt_field()
sculpt=surface_mesh(field)
for vertex in sculpt.vertices:
    vertex.co.x*=.85
    vertex.co.z*=.72
for info in nail_info:
    tip=list(info['tip']);tip[0]*=.85;tip[2]*=.72;info['tip']=tip
    axis=list(info['axis']);axis[0]*=.85;axis[2]*=.72;info['axis']=axis
    info['radius']*=.85
reports=[]

def bind_native_maps(material,prefix,strength):
    nodes=material.node_tree.nodes;links=material.node_tree.links
    principled=next(n for n in nodes if n.type=='BSDF_PRINCIPLED')
    for suffix,target in [('color','Base Color'),('rough','Roughness'),('normal','Normal')]:
        texture=nodes.new('ShaderNodeTexImage')
        image=bpy.data.images.load(str(SOURCE.parent/'textures'/(prefix+'_'+suffix+'.png')),check_existing=True)
        if suffix!='color':image.colorspace_settings.name='Non-Color'
        texture.image=image
        if suffix=='normal':
            normal=nodes.new('ShaderNodeNormalMap');normal.inputs['Strength'].default_value=strength
            links.new(texture.outputs['Color'],normal.inputs['Color']);links.new(normal.outputs['Normal'],principled.inputs['Normal'])
        else:links.new(texture.outputs['Color'],principled.inputs[target])

def add_group(obj,name):
    group=obj.vertex_groups.new(name=name)
    group.add(list(range(len(obj.data.vertices))),1.0,'REPLACE')

def rig_thumb(hand,side):
    """Skin and thumbnail share the distal thumb bone, including the cuticle."""
    mirror=-1 if side=='left' else 1
    def point(p):return (p[0]*.85*mirror,p[1],p[2]*.72)
    path=THUMB_POINTS
    bpy.ops.object.select_all(action='DESELECT')
    data=bpy.data.armatures.new('Hand anatomy')
    rig=bpy.data.objects.new('HandRig',data);bpy.context.collection.objects.link(rig)
    rig.select_set(True);bpy.context.view_layer.objects.active=rig
    bpy.ops.object.mode_set(mode='EDIT')
    root=data.edit_bones.new('Palm');root.head=(0,-.10,0);root.tail=(0,.03,0)
    names=['ThumbMetacarpal','ThumbProximal','ThumbDistal']
    parent=root
    for i,name in enumerate(names):
        bone=data.edit_bones.new(name);bone.head=point(path[i]);bone.tail=point(path[i+1]);bone.parent=parent
        parent=bone
    finger_names=['Index','Middle','Ring','Pinky']
    # Three editable phalanges per finger, with each nail following its distal bone.
    for label,(x,y,length,r,splay) in zip(finger_names,FINGERS):
        points=[(x+splay*length*t,y+length*t,z*.72) for t,z in zip(FINGER_T,finger_profile(r/.85))]
        parent=root
        for i,suffix in enumerate(['Proximal','Middle','Distal']):
            bone=data.edit_bones.new(label+suffix)
            bone.head=(points[i][0]*mirror,points[i][1],points[i][2])
            bone.tail=(points[i+1][0]*mirror,points[i+1][1],points[i+1][2])
            bone.parent=parent;parent=bone
    bpy.ops.object.mode_set(mode='OBJECT')
    groups={name:hand.vertex_groups.new(name=name) for name in ['Palm']+names}
    finger_groups={label+suffix:hand.vertex_groups.new(name=label+suffix) for label in finger_names for suffix in ['Proximal','Middle','Distal']}
    finger_nails=[hand.vertex_groups['Nail_Finger_%d'%i].index for i in range(4)]
    nail_index=hand.vertex_groups['Nail_Thumb'].index
    cuticle_index=hand.vertex_groups['Cuticle_4'].index
    nail_vertices=[]
    def smooth(a,b,x):
        t=max(0,min(1,(x-a)/(b-a)));return t*t*(3-2*t)
    for vertex in hand.data.vertices:
        x=vertex.co.x/(.85*mirror);y=vertex.co.y
        membership={g.group for g in vertex.groups}
        nail_or_fold=nail_index in membership or cuticle_index in membership
        finger_nail=next((i for i,index in enumerate(finger_nails) if index in membership),None)
        if finger_nail is not None:
            finger_groups[finger_names[finger_nail]+'Distal'].add([vertex.index],1.0,'REPLACE')
            continue
        if not nail_or_fold and y>.045 and x>-.061:
            fi=min(range(4),key=lambda i:abs(vertex.co.x-mirror*FINGERS[i][0]))
            fx,fy,length,r,splay=FINGERS[fi]
            t=(y-fy)/length
            finger=smooth(-.10,.10,t)
            middle=smooth(.32,.44,t);distal=smooth(.64,.76,t)
            groups['Palm'].add([vertex.index],1-finger,'REPLACE')
            for suffix,weight in zip(['Proximal','Middle','Distal'],[finger*(1-middle),finger*middle*(1-distal),finger*distal]):
                if weight>0:finger_groups[finger_names[fi]+suffix].add([vertex.index],weight,'REPLACE')
            continue
        if nail_or_fold:
            weights=[0,0,0,1]
            if nail_index in membership:nail_vertices.append(vertex.index)
        else:
            thumb=smooth(-.047,-.064,x)*smooth(-.055,-.020,y)
            proximal=smooth(path[1][1]-.007,path[1][1]+.007,y)
            distal=smooth(path[2][1]-.005,path[2][1]+.005,y)
            weights=[1-thumb,thumb*(1-proximal),thumb*proximal*(1-distal),thumb*distal]
        total=sum(weights)
        for name,weight in zip(['Palm']+names,weights):
            if weight>0:groups[name].add([vertex.index],weight/total,'REPLACE')
    modifier=hand.modifiers.new('Thumbnail follows distal thumb','ARMATURE');modifier.object=rig
    hand.parent=rig
    skin_group=hand.vertex_groups['ContinuousSkin'].index
    skin_faces=[tuple(poly.vertices) for poly in hand.data.polygons if skin_group in {g.group for g in hand.data.vertices[poly.vertices[0]].groups}]
    worst=0.0
    for angle in [-.20,0,.20]:
        bone=rig.pose.bones['ThumbDistal'];bone.rotation_mode='XYZ';bone.rotation_euler.x=angle
        bpy.context.view_layer.update()
        evaluated=hand.evaluated_get(bpy.context.evaluated_depsgraph_get());mesh=evaluated.to_mesh()
        tree=BVHTree.FromPolygons([v.co for v in mesh.vertices],skin_faces)
        worst=max(worst,max(tree.find_nearest(mesh.vertices[i].co)[3] for i in nail_vertices))
        evaluated.to_mesh_clear()
    rig.pose.bones['ThumbDistal'].rotation_euler.x=0
    bpy.context.view_layer.update()
    assert worst<.0004,'Thumbnail detached during thumb flexion'
    return {'thumbnail_bone':'ThumbDistal','thumbnail_weight':1.0,'tested_thumb_angles_radians':[-.20,0,.20],'max_animated_nail_clearance_mm':worst*1000}

def unwrap_skin(obj):
    uv=obj.data.uv_layers.get('DetailUV') or obj.data.uv_layers.new(name='DetailUV')
    obj.data.update()
    for polygon in obj.data.polygons:
        palmar=polygon.normal.z<0
        for index in polygon.loop_indices:
            p=obj.data.vertices[obj.data.loops[index].vertex_index].co
            uu=(p.x+.13)/.24*.5+(.5 if palmar else 0)
            uv.data[index].uv=(uu,(p.y+.13)/.35)

def ray_surface(tree,p,normal):
    point,hit_normal,face,distance=tree.ray_cast(Vector(p)+normal*.045,-normal,.09)
    if point is None:
        point,hit_normal,face,distance=tree.find_nearest(Vector(p))
    if point is None:raise RuntimeError('A nail or hair sample missed the hand surface')
    return point,hit_normal

def nail_mesh(info,index,tree,material,cuticle):
    axis=Vector(info['axis']).normalized()
    normal=Vector((-.995,0,.10)) if info['thumb'] else Vector((0,0,1))
    normal=(normal-axis*normal.dot(axis)).normalized()
    across=axis.cross(normal).normalized()
    tip=Vector(info['tip'])
    length=.0145 if info['thumb'] else (.0155 if index<3 else .0128)
    width=info['radius']*(1.10 if info['thumb'] else 1.33)
    # The endpoint is the centre of the soft fingertip cap, not its outer edge.
    # Place the keratin edge near that cap's end instead of halfway down the digit.
    tip_radius=info['radius']/.85
    center=tip+axis*(tip_radius*.80-length*.5)
    verts=[];coords=[];faces=[]
    nx,ny=10,16
    for j in range(ny+1):
        v=j/ny
        # The sidewalls taper gently at the cuticle and round off at the free edge.
        edge_taper=.77+.23*math.sin(math.pi*v)**.45
        for i in range(nx+1):
            u=i/nx
            p=center+axis*((v-.5)*length)+across*((u-.5)*width*edge_taper)
            hit,n=ray_surface(tree,p,normal)
            point=hit+n*.00012
            verts.append(tuple(point));coords.append((u,v))
    for j in range(ny):
        for i in range(nx):
            a=j*(nx+1)+i;faces.append((a,a+1,a+nx+2,a+nx+1))
    mesh=bpy.data.meshes.new('Curved nail plate');mesh.from_pydata(verts,[],faces);mesh.update()
    obj=bpy.data.objects.new('Nail_Thumb' if info['thumb'] else 'Nail_Finger_%d'%index,mesh)
    bpy.context.collection.objects.link(obj);finish(obj,obj.name,material,True)
    bm=bmesh.new();bm.from_mesh(mesh);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    if sum(face.normal.dot(normal) for face in bm.faces)<0:bmesh.ops.reverse_faces(bm,faces=list(bm.faces))
    bm.to_mesh(mesh);bm.free()
    uv=mesh.uv_layers.new(name='DetailUV')
    for poly in mesh.polygons:
        for li in poly.loop_indices:uv.data[li].uv=coords[mesh.loops[li].vertex_index]
    add_group(obj,obj.name)
    # A very fine skin-colored proximal fold seats the plate in the distal phalanx.
    rim=[]
    for i in range(nx+1):
        p=Vector(verts[i]);rim.append(tuple(p-normal*.00009))
    fold=line('Cuticle_%d'%index,rim,.00022,cuticle)
    fold.data.resolution_u=2;fold.data.bevel_resolution=1
    distances=[tree.find_nearest(Vector(p))[3] for p in verts]
    return {'name':obj.name,'axis':list(axis),'normal':list(normal),'min_clearance_mm':float(min(distances)*1000),'max_clearance_mm':float(max(distances)*1000),'plate_width_mm':width*1000,'plate_length_mm':length*1000}

for side in ['right','left']:
    reset()
    skin=mat('Skin / Anatomical PBR',(.64,.42,.315),.62)
    nail=mat('Natural nail / Pink bed and keratin edge',(.655,.435,.398),.34)
    cuticle=mat('Skin / Cuticle',(.64,.42,.315),.66)
    hairmat=mat('Fine vellus hair',(.19,.115,.073),.86)
    bind_native_maps(skin,'hand_skin',.23)
    bind_native_maps(cuticle,'hand_skin',.23)
    bind_native_maps(nail,'hand_nail',.12)
    body=bpy.data.objects.new('WristUpHand',sculpt.copy())
    bpy.context.collection.objects.link(body);body.data.materials.append(skin)
    bpy.context.view_layer.objects.active=body;body.select_set(True)
    sm=body.modifiers.new('Subtle surface relaxation','SMOOTH');sm.factor=.30;sm.iterations=3
    bpy.ops.object.modifier_apply(modifier=sm.name)
    dec=body.modifiers.new('Runtime surface budget','DECIMATE');dec.ratio=.15
    bpy.ops.object.modifier_apply(modifier=dec.name)
    # Shallow transverse flexion grooves deform the surface rather than sitting on it as dark strips.
    for vertex in body.data.vertices:
        x,y,z=vertex.co
        for px,py,length,r,splay in FINGERS:
            for t in [.37,.69]:
                cx=px+splay*length*t
                local_x=(x-cx)/r
                yy=py+length*t+.0015*local_x*local_x
                weight=math.exp(-((y-yy)/.0012)**2)*math.exp(-(local_x/.88)**6)
                if z>.004:vertex.co.z-=.00024*weight
                elif z<-.004:vertex.co.z+=.00020*weight
    bm=bmesh.new();bm.from_mesh(body.data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(body.data);bm.free()
    for p in body.data.polygons:p.use_smooth=True
    # The palm and all five digits must be one connected skin surface.
    bm=bmesh.new();bm.from_mesh(body.data)
    unseen=set(bm.verts);components=0
    while unseen:
        components+=1;pending=[unseen.pop()]
        while pending:
            vertex=pending.pop()
            for edge in vertex.link_edges:
                other=edge.other_vert(vertex)
                if other in unseen:unseen.remove(other);pending.append(other)
    bm.free()
    assert components==1,'A finger or palm skin component is detached'
    unwrap_skin(body);add_group(body,'ContinuousSkin')
    bm=bmesh.new();bm.from_mesh(body.data);tree=BVHTree.FromBMesh(bm);bm.free()
    nail_report=[nail_mesh(info,i,tree,nail,cuticle) for i,info in enumerate(nail_info)]
    # Sparse fine hair belongs only on the dorsum and proximal phalanges.
    for i in range(66):
        if i<50:
            x=random.uniform(-.048,.048);y=random.uniform(-.087,.039)
        else:
            px,py,length,r,splay=FINGERS[i%4]
            y=py+length*random.uniform(.12,.30);x=px+splay*(y-py)+random.uniform(-r*.4,r*.4)
        p,n=ray_surface(tree,Vector((x,y,.0)),Vector((0,0,1)))
        if n.z<.55:continue
        length=random.uniform(.0014,.0031)
        drift=Vector((random.uniform(-.0005,.0005),length,0))
        points=[p+n*.00006,p+drift*.45+n*.00044,p+drift+n*.00011]
        h=line('Vellus_%02d'%i,[tuple(k) for k in points],.000075,hairmat)
        h.data.resolution_u=3;h.data.bevel_resolution=0
        h.data.splines[0].bezier_points[0].radius=.65
        h.data.splines[0].bezier_points[-1].radius=.08
    # Convert detail curves and preserve separate selection groups.
    bpy.ops.object.select_all(action='SELECT')
    bpy.context.view_layer.objects.active=body
    bpy.ops.object.convert(target='MESH')
    for obj in bpy.context.selected_objects:
        if obj!=body:
            if not obj.vertex_groups:add_group(obj,obj.name)
            if obj.data.uv_layers.get('DetailUV') is None:unwrap_skin(obj)
    bpy.ops.object.join();hand=bpy.context.object;hand.name='WristUpHand'
    if side=='left':
        hand.scale.x=-1
        bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
        bm=bmesh.new();bm.from_mesh(hand.data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(hand.data);bm.free()
    # Closure is rigid hand rotation/translation, stopped by per-digit collision in Godot.
    # Never collapse the fingers or palm onto a shared plane.
    assert all(r['max_clearance_mm']<1.1 for r in nail_report),'A nail plate is floating above the actual mesh'
    hand['reference_packet']='hand_revision_brief.json'
    hand['source_notes']='Wrist up only. Skin/nails/cuticles/hair selectable with vertex groups.'
    binding=rig_thumb(hand,side)
    report={'side':side,'triangles':sum(len(p.vertices)-2 for p in hand.data.polygons),'closure':'Ready/closed runtime finger bone poses, whole palms rotate together, per-phalange contact','connected_skin_components':components,'thumb_binding':binding,'nails':nail_report,'sleeves':False,'wrist_fade_range_m':[-.118,-.074]}
    reports.append(report)
    export('hand_'+side)
    print('WRIST HAND',side,report['triangles'],'triangles; anatomical surface retained',flush=True)

(SOURCE/'hand-contact-qa.json').write_text(json.dumps(reports,indent=2))
(SOURCE/'hand-reference-notes.json').write_text(json.dumps({'packet':'hand_revision_brief.json','references':['User supplied dorsal hand and pressed-palm photographs, 2026-12-31'],'changes':['Wrist-up cut and graphical fade','Two-sided anatomical skin atlas','Nails seated on the final skin mesh','Pink nail bed, lunula, thin keratin free edge and cuticle','Shallow folds and sparse dorsal hair','No flattening morphs; rigid closure stops at individual digit/palm collision; natural gaps allowed'],'approval':'Candidate awaiting user aesthetic review; technical checks do not imply approval'},indent=2))
