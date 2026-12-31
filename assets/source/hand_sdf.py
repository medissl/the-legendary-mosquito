"""Continuous anatomical base surface for the wrist-up hand asset."""
import bpy,bmesh,numpy as np

VOXEL=.0021
xs=np.arange(-.135,.105,VOXEL)
ys=np.arange(-.133,.222,VOXEL)
zs=np.arange(-.065,.052,VOXEL)
X,Y,Z=np.meshgrid(xs,ys,zs,indexing='ij')
THUMB_POINTS=[(-.043,-.044,-.008),(-.068,-.004,-.016),(-.081,.045,-.023),(-.080,.078,-.023)]
FINGER_T=[0,.38,.70,.94]

def finger_profile(radius):
    # Place the phalange centres above their pads; keep the complete oval sections.
    # This gives a straight clap-ready finger without flattening its vertices.
    return [radius*factor/1.10-.025 for factor in [1.03,.96,.83,.70]]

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
    widths=np.interp(Y,[-.12,-.095,-.065,-.015,.042,.079],[.032,.035,.047,.064,.066,.054])
    depths=np.interp(Y,[-.12,-.095,-.065,-.015,.042,.079],[.020,.022,.023,.022,.017,.011])
    radial=(((np.abs((X-.001)/widths)**2.65+np.abs(Z/depths)**2.65)**(1/2.65))-1)*depths
    top=.060+.020*np.exp(-((X+.014)/.041)**2)-.014/(1+np.exp(-(X-.031)/.009))
    dy=np.maximum(-.123-Y,Y-top)
    field=np.sqrt(np.maximum(radial,0)**2+np.maximum(dy,0)**2)+np.minimum(np.maximum(radial,dy),0)
    # Thenar and hypothenar mass blend beneath the surface, without separate visible pads.
    field=smooth_union(field,ellipsoid_distance((-.036,-.010,-.015),(.029,.046,.0235)),.006)
    field=smooth_union(field,ellipsoid_distance((.039,-.014,-.006),(.022,.044,.017)),.010)
    fingers=[(-.049,.064,.108,.0148,-.065),(-.015,.075,.122,.0156,-.01),(.019,.069,.115,.0147,.04),(.047,.049,.088,.0121,.13)]
    nails=[]
    for px,py,length,r,splay in fingers:
        points=[]
        for t,z in zip(FINGER_T,finger_profile(r)):
            points.append((px+splay*length*t,py+length*t,z))
        radii=[r*1.03,r*.96,r*.83,r*.70]
        for i in range(3):
            field=smooth_union(field,capsule(points[i],points[i+1],radii[i],radii[i+1]),.004 if i else .008)
        nails.append({'tip':points[-1],'axis':tuple(np.array(points[-1])-np.array(points[-2])),'radius':r*.70,'length':length,'thumb':False})
    thumb=THUMB_POINTS
    for i,(ra,rb) in enumerate([(.0205,.019),(.019,.016),(.016,.0128)]):
        field=smooth_union(field,capsule(thumb[i],thumb[i+1],ra,rb),.012 if i==0 else .006)
    nails.append({'tip':thumb[-1],'axis':tuple(np.array(thumb[-1])-np.array(thumb[-2])),'radius':.0128,'length':.075,'thumb':True})
    # Rounded interdigital clefts stop the palm union climbing up the proximal
    # phalanges. The web stays connected below each anatomical finger root.
    for a,b in zip(fingers,fingers[1:]):
        floor=(a[1]+b[1])*.5+.014
        ax=a[0]+a[4]*np.maximum(Y-a[1],0)
        bx=b[0]+b[4]*np.maximum(Y-b[1],0)
        mid=(ax+bx)*.5
        slot=np.sqrt((X-mid)**2+np.maximum(floor+.0018-Y,0)**2)-.0018
        field=np.maximum(field,-slot)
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

