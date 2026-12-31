"""Reference-led continuous hand sculpt, with smooth anatomical junctions.
No added knuckle spheres. Smooth signed-distance unions are meshed as one skin surface.
Study: Evan-Amos, Human-Hands-Front-Back, Wikimedia Commons; clap/prayer side-view
photographs studied via image search. Photos are references, never game textures.
"""
import sys, math, json
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from generate_models import reset,mat,finish,line,export,SOURCE,OUT
import bpy,bmesh,numpy as np

VOXEL=.0021
xs=np.arange(-.135,.105,VOXEL)
ys=np.arange(-.218,.222,VOXEL)
zs=np.arange(-.065,.052,VOXEL)
X,Y,Z=np.meshgrid(xs,ys,zs,indexing='ij')

def smooth_union(a,b,k):
    h=np.maximum(k-np.abs(a-b),0)/k
    return np.minimum(a,b)-h*h*k*.25

def capsule(a,b,ra,rb):
    a=np.array(a);b=np.array(b);v=b-a
    # Phalanges have a slightly flattened oval, not a round tube cross-section.
    px=X-a[0];py=Y-a[1];pz=(Z-a[2])*1.10
    vv=np.array([v[0],v[1],v[2]*1.10])
    t=np.clip((px*vv[0]+py*vv[1]+pz*vv[2])/np.dot(vv,vv),0,1)
    return np.sqrt((px-vv[0]*t)**2+(py-vv[1]*t)**2+(pz-vv[2]*t)**2)-(ra+(rb-ra)*t)

def ellipsoid_distance(center,radii):
    q=((X-center[0])/radii[0])**2+((Y-center[1])/radii[1])**2+((Z-center[2])/radii[2])**2
    return (np.sqrt(q)-1)*min(radii)

def sculpt_field():
    widths=np.interp(Y,[-.20,-.13,-.075,-.015,.042,.079],[.032,.035,.048,.064,.066,.054])
    depths=np.interp(Y,[-.20,-.13,-.075,-.015,.042,.079],[.021,.022,.024,.023,.017,.011])
    radial=(((np.abs((X-.001)/widths)**2.65+np.abs(Z/depths)**2.65)**(1/2.65))-1)*depths
    dy=np.maximum(-.20-Y,Y-.079)
    field=np.sqrt(np.maximum(radial,0)**2+np.maximum(dy,0)**2)+np.minimum(np.maximum(radial,dy),0)
    # Thenar and hypothenar mass blend beneath the surface, without separate visible pads.
    field=smooth_union(field,ellipsoid_distance((-.036,-.010,-.009),(.029,.046,.018)),.012)
    field=smooth_union(field,ellipsoid_distance((.039,-.014,-.006),(.022,.044,.017)),.010)
    fingers=[(-.049,.064,.108,.0148,-.065),(-.015,.075,.122,.0156,-.01),(.019,.069,.115,.0147,.04),(.047,.049,.088,.0121,.13)]
    nails=[]
    for px,py,length,r,splay in fingers:
        points=[]
        for t in [0,.38,.70,.94]:
            points.append((px+splay*length*t,py+length*t,-.008*t*t))
        radii=[r*1.03,r*.96,r*.83,r*.70]
        for i in range(3):
            field=smooth_union(field,capsule(points[i],points[i+1],radii[i],radii[i+1]),.006 if i else .011)
        nails.append((points[-1],r*.70,length))
    thumb=[(-.047,-.026,-.004),(-.074,.000,-.008),(-.094,.029,-.013),(-.103,.050,-.016)]
    for i,(ra,rb) in enumerate([(.022,.020),(.020,.017),(.017,.0135)]):
        field=smooth_union(field,capsule(thumb[i],thumb[i+1],ra,rb),.012 if i==0 else .006)
    nails.append((thumb[-1],.0135,.075))
    return field,nails

def surface_mesh(field):
    corners=np.array([(0,0,0),(1,0,0),(1,1,0),(0,1,0),(0,0,1),(1,0,1),(1,1,1),(0,1,1)])
    tets=[(0,5,1,6),(0,1,2,6),(0,2,3,6),(0,3,7,6),(0,7,4,6),(0,4,5,6)]
    samples=[field[a:a+len(xs)-1,b:b+len(ys)-1,c:c+len(zs)-1] for a,b,c in corners]
    lower=np.minimum.reduce(samples);upper=np.maximum.reduce(samples)
    cells=np.argwhere((lower<0)&(upper>=0))
    verts=[];faces=[];cache={}
    def crossing(i,j,indices,values):
        ai=tuple(indices[i]);bi=tuple(indices[j]);key=tuple(sorted([ai,bi]))
        if key in cache:return cache[key]
        f=values[i]/(values[i]-values[j])
        p=indices[i]+f*(indices[j]-indices[i])
        co=(xs[0]+p[0]*VOXEL,ys[0]+p[1]*VOXEL,zs[0]+p[2]*VOXEL)
        idx=len(verts);verts.append(co);cache[key]=idx;return idx
    for cell in cells:
        ind=cell+corners;v=[field[tuple(p)] for p in ind]
        for tet in tets:
            inside=[i for i in tet if v[i]<0];outside=[i for i in tet if v[i]>=0]
            if not inside or not outside:continue
            if len(inside)==1:
                faces.append(tuple(crossing(inside[0],j,ind,v) for j in outside))
            elif len(inside)==3:
                faces.append(tuple(crossing(outside[0],j,ind,v) for j in inside[::-1]))
            else:
                a,b=inside;c,d=outside
                ac=crossing(a,c,ind,v);ad=crossing(a,d,ind,v);bc=crossing(b,c,ind,v);bd=crossing(b,d,ind,v)
                faces.extend([(ac,bc,bd),(ac,bd,ad)])
    mesh=bpy.data.meshes.new('Continuous anatomical skin');mesh.from_pydata(verts,[],faces);mesh.update()
    bm=bmesh.new();bm.from_mesh(mesh);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    if bm.calc_volume(signed=True)<0:bmesh.ops.reverse_faces(bm,faces=list(bm.faces))
    bm.to_mesh(mesh);bm.free()
    return mesh

def rings(name,sections,material):
    vertices=[];faces=[];n=24
    for cx,cy,cz,w,d in sections:
        for i in range(n):
            a=math.tau*i/n;vertices.append((cx+math.cos(a)*w,cy,cz+math.sin(a)*d))
    for j in range(len(sections)-1):
        for i in range(n):
            a=j*n+i;b=j*n+(i+1)%n;faces.append((a,b,b+n,a+n))
    faces += [tuple(range(n-1,-1,-1)),tuple((len(sections)-1)*n+i for i in range(n))]
    mesh=bpy.data.meshes.new(name);mesh.from_pydata(vertices,[],faces);mesh.update()
    o=bpy.data.objects.new(name,mesh);bpy.context.collection.objects.link(o);return finish(o,name,material,True)

field,nail_info=sculpt_field()
sculpt=surface_mesh(field)
def skin_height(px,py):
    ix=int(np.clip(round((px-xs[0])/VOXEL),0,len(xs)-1))
    iy=int(np.clip(round((py-ys[0])/VOXEL),0,len(ys)-1))
    column=field[ix,iy]
    inside=np.flatnonzero(column<0)
    if not len(inside):return .0
    iz=int(inside[-1])
    if iz>=len(zs)-1:return float(zs[iz])
    t=float(column[iz]/(column[iz]-column[iz+1]))
    return float(zs[iz]+t*VOXEL)
for side in ['right','left']:
    reset()
    skin=mat('Skin / satin warm undertone',(.60,.38,.265),.62)
    keratin=mat('Natural nail / translucent rose',(.53,.35,.285),.54)
    folds=mat('Shallow skin folds',(.39,.24,.165),.8)
    cotton=mat('Cotton night shirt',(.075,.115,.135),.96)
    thread=mat('Cuff topstitch',(.15,.205,.22),.96)
    o=bpy.data.objects.new('SculptedHand',sculpt.copy());bpy.context.collection.objects.link(o);o.data.materials.append(skin)
    bpy.context.view_layer.objects.active=o;o.select_set(True)
    sm=o.modifiers.new('Surface relaxation','SMOOTH');sm.factor=.35;sm.iterations=3;bpy.ops.object.modifier_apply(modifier=sm.name)
    dec=o.modifiers.new('Game surface','DECIMATE');dec.ratio=.12;bpy.ops.object.modifier_apply(modifier=dec.name)
    for p in o.data.polygons:p.use_smooth=True
    for idx,(p,r,length) in enumerate(nail_info):
        cx,cy,cz=p;cy-=.004
        nail=rings('Nail %d'%idx,[(cx,cy-.010,cz+r*.78,r*.45,.0004),(cx,cy-.007,cz+r*.85,r*.65,.0008),(cx,cy+.007,cz+r*.80,r*.61,.0008),(cx,cy+.011,cz+r*.72,r*.30,.0004)],keratin)
        for v in nail.data.vertices:
            sign=1 if v.co.z>cz+r*.79 else -1
            v.co.z=skin_height(v.co.x,v.co.y)+.00085+sign*.00025
    for px,py,length,r,splay in [(-.049,.064,.108,.0148,-.065),(-.015,.075,.122,.0156,-.01),(.019,.069,.115,.0147,.04),(.047,.049,.088,.0121,.13)]:
        for t in [.38,.70]:
            xx=px+splay*length*t;yy=py+length*t
            pts=[(xx+u*r*.62,yy+.001*(u*u),skin_height(xx+u*r*.62,yy)+.00035) for u in [-1,0,1]]
            c=line('Finger flexion fold',pts,.00019,folds);c.data.resolution_u=4;c.data.bevel_resolution=1
    for name,points in [
        ('Thenar crease',[(-.027,.047,-.023),(-.014,.017,-.025),(-.023,-.031,-.026)]),
        ('Distal crease',[(-.048,.050,-.017),(-.018,.038,-.024),(.018,.033,-.023),(.047,.026,-.018)]),
        ('Palm crease',[(.049,.003,-.019),(.018,-.010,-.025),(-.007,-.034,-.024)])]:
        c=line(name,points,.00025,folds);c.data.resolution_u=5;c.data.bevel_resolution=1
    sleeve=rings('Cotton sleeve',[(0,-.42,0,.055,.037),(0,-.29,0,.045,.031),(0,-.178,0,.039,.026)],cotton)
    cuff=rings('Folded cuff',[(0,-.203,0,.042,.029),(0,-.181,0,.041,.028),(0,-.173,0,.039,.027)],cotton)
    for yy in [-.197,-.179]:
        pts=[(.041*math.cos(i*math.tau/12),yy,.028*math.sin(i*math.tau/12)) for i in range(13)]
        c=line('Cuff stitched hem',pts,.0004,thread);c.data.resolution_u=3;c.data.bevel_resolution=0
    # Prepare every skin-related surface for one shared relaxed-pose morph.
    bpy.ops.object.select_all(action='DESELECT')
    for node in bpy.context.scene.objects:
        if not node.name.startswith(('Cotton sleeve','Folded cuff','Cuff stitched')):node.select_set(True)
    bpy.context.view_layer.objects.active=o;bpy.ops.object.convert(target='MESH');bpy.ops.object.join()
    hand=bpy.context.object;hand.name='SculptedHand'
    uv=hand.data.uv_layers.new(name='SkinProjection')
    for poly in hand.data.polygons:
        for li in poly.loop_indices:
            v=hand.data.vertices[hand.data.loops[li].vertex_index].co
            uv.data[li].uv=((v.x+.13)/.24,(v.y+.22)/.44)
    if side=='left':
        bpy.ops.object.select_all(action='SELECT')
        for node in bpy.context.selected_objects:node.scale.x=-1
        bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
        for node in bpy.context.selected_objects:
            if node.type=='MESH':
                bm=bmesh.new();bm.from_mesh(node.data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(node.data);bm.free()
    hand.shape_key_add(name='Basis');cup=hand.shape_key_add(name='NaturalCup')
    for v in cup.data:
        t=max(0,min(1,(v.co.y-.065)/.125));v.co.z-=.018*t*t;v.co.y-=.004*t*t
    export('hand_'+side)
    print('HAND',side,'triangles',sum(len(p.vertices)-2 for p in hand.data.polygons),flush=True)

(SOURCE/'hand-reference-notes.json').write_text(json.dumps({
    'reference':'https://commons.wikimedia.org/wiki/File:Human-Hands-Front-Back.jpg',
    'pose_studies':['open palm and dorsum','side view of hands ready to clap','palms together at clap contact'],
    'observed_relationships':['Middle finger longest; index and ring nearly equal; pinky starts lower.','Thumb opposes palm from its side; thenar pad is continuous with palm.','MCP bases blend into palm without round attached knuckle objects.','Ready-to-clap hands form a shallow cup; contact flattens the palms and fingers.'],
    'source_policy':'Reference study only; no photograph copied into the game.'},indent=2))
