"""Original nightstand controls. Blender 5; editable scene and GLB export."""
import sys,math,json
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
import bpy
from mathutils import Vector
from generate_models import reset,mat,cube,cylinder,ellipsoid,line,text,export,SOURCE
reset()
wood=mat('Walnut / nightstand',(.17,.075,.035),.48)
edge=mat('Walnut edge',(.095,.040,.021),.52)
floor=mat('Midnight blue floor',(.026,.057,.080),.86)
black=mat('Alarm / charcoal rubber',(.018,.024,.029),.53)
screen=mat('Alarm / smoked display',(.008,.016,.020),.25)
amber=mat('Clock phosphor',(.96,.38,.10),.38,emission=1.7)
paper=mat('Notebook / warm paper',(.69,.63,.48),.9)
ink=mat('Printed midnight ink',(.035,.060,.072),.88)
cream=mat('Printed ivory',(.72,.75,.66),.64)
green=mat('Bug spray / petrol enamel',(.035,.19,.18),.38,metal=.25)
brass=mat('Lamp / aged brass',(.34,.22,.095),.35,metal=.8)
shade=mat('Lamp / amber linen',(.58,.34,.14),.88)
wire=mat('Lamp cable',(.016,.019,.021),.85)
red=mat('Switch indicator',(.6,.05,.018),.4,emission=.4)
switch_glow=mat('Switch backlight',(.72,.51,.24),.4,emission=.35)
linen=mat('Bed / midnight linen',(.035,.083,.12),.92)
pillow=mat('Bed / faded blue cotton',(.14,.23,.28),.94)
mono=bpy.data.fonts.load('C:/Windows/Fonts/consola.ttf')
serif=bpy.data.fonts.load('C:/Windows/Fonts/georgiab.ttf')
industrial=bpy.data.fonts.load('C:/Windows/Fonts/consolab.ttf')

def lettering(name,body,xy,size,material,font=mono,z=.872):
    obj=text(name,body,(xy[0],xy[1],z),size,material,rotation=(0,0,0))
    obj.data.font=font;obj.data.align_x='CENTER';obj.data.align_y='CENTER'
    return obj

def group(name,objects):
    root=bpy.data.objects.new(name,None);bpy.context.collection.objects.link(root)
    for obj in objects: obj.parent=root
    return root

cube('Night floor',(0,0,-.06),(6,5,.1),floor,.02)
cube('Thick walnut tabletop',(0,0,.79),(2.35,1.60,.12),wood,.035)
cube('Dark chamfer below top',(0,0,.724),(2.25,1.51,.03),edge,.015)
for x in [-.94,.94]:
    for y in [-.60,.60]:cube('Tapered nightstand leg',(x,y,.35),(.075,.075,.70),edge,.012)
cube('Bedroom wall',(0,1.78,1.10),(6,.10,2.2),floor,.02)
cube('Bed edge',(-1.77,.0,.43),(.82,2.0,.24),linen,.10)
cube('Pillow',(-1.77,.64,.61),(.61,.40,.14),pillow,.11)
for i in range(4):
    line('Blanket fold %d'%i,[(-2.1,-.65+i*.23,.565),(-1.8,-.69+i*.23,.59),(-1.4,-.63+i*.23,.56)],.006,linen)
# Fine original wood grain follows the real tabletop, not a UI background grid.
for i in range(19):
    y=-.70+i*.077
    line('Walnut grain %02d'%i,[(-1.1,y,.852),(-.25,y+.009*math.sin(i),.852),(.55,y+.008,.852),(1.1,y-.003,.852)],.0006,edge)

before=set(bpy.context.scene.objects)
cube('Clock weighted casing',(-.60,.25,.904),(.65,.39,.105),black,.028)
cube('Clock recessed face',(-.60,.25,.960),(.566,.307,.009),screen,.012)
lettering('Clock time','9:00',(-.65,.282),.142,amber,z=.967)
lettering('Clock period','PM',(-.385,.285),.060,amber,z=.967)
lettering('Start engraving','START',(-.60,.145),.056,cream,z=.969)
for x in [-.82,-.76,-.70]:cube('Alarm top key',(x,.461,.93),(.034,.017,.012),black,.004)
group('StartProp',set(bpy.context.scene.objects)-before)

before=set(bpy.context.scene.objects)
a=(.38,.02,.959);b=(.68,.43,.959)
cylinder('Bug spray can',a,b,.096,green,48)
cylinder('Spray bottom rim',(.375,.013,.959),(.39,.034,.959),.100,brass,40)
cylinder('Black spray cap',(.68,.43,.959),(.741,.513,.959),.078,black,32)
cube('Spray nozzle',(.742,.515,1.025),(.034,.035,.022),cream,.004)
label=lettering('Options wrapped label','OPTIONS',(0,0),.067,cream,font=industrial,z=0)
bpy.ops.object.select_all(action='DESELECT');label.select_set(True);bpy.context.view_layer.objects.active=label
bpy.ops.object.convert(target='MESH')
axis=Vector((.30,.41,0)).normalized();across=Vector((-axis.y,axis.x,0));center=Vector((.53,.25,.959))
for vertex in label.data.vertices:
    u,v,w=vertex.co;angle=v/.096
    vertex.co=center+axis*u+across*(.097*math.sin(angle))+Vector((0,0,.097*math.cos(angle)+w))
label.data.update()
group('OptionsProp',set(bpy.context.scene.objects)-before)

before=set(bpy.context.scene.objects)
cube('Notebook cloth cover',(-.53,-.425,.863),(.67,.425,.025),green,.009)
# A folded, asymmetric paper edge makes this a notebook page, not a rectangle button.
verts=[(-.845,-.625,.881),(-.225,-.625,.881),(-.196,-.585,.889),(-.215,-.215,.881),(-.845,-.215,.881)]
mesh=bpy.data.meshes.new('Dog-eared page');mesh.from_pydata(verts,[],[(0,1,2,3,4)]);mesh.materials.append(paper)
obj=bpy.data.objects.new('Notebook paper',mesh);bpy.context.collection.objects.link(obj)
for i in range(6):line('Notebook ruling %d'%i,[(-.79,-.58+i*.052,.884),(-.26,-.58+i*.052,.884)],.00055,ink)
lettering('Creator heading','CREATOR',(-.535,-.315),.085,ink,font=industrial,z=.889)
for y in [-.55,-.44,-.33]:line('Notebook binding',[(-.861,y,.875),(-.844,y,.895),(-.826,y,.875)],.0025,brass)
cylinder('Wood pencil',(-.12,-.61,.89),(.12,-.27,.89),.008,wood,8)
cylinder('Pencil graphite',(.12,-.27,.89),(.135,-.247,.89),.008,ink,8,r2=.0004)
group('CreatorProp',set(bpy.context.scene.objects)-before)

before=set(bpy.context.scene.objects)
ellipsoid('Lamp heavy base',(.72,-.40,.875),(.255,.185,.030),brass,40,20)
cube('Lamp switch surround',(.72,-.43,.914),(.15,.12,.018),black,.009)
lever=cube('Lamp rocker switch',(.72,-.43,.936),(.091,.065,.025),switch_glow,.008);lever.rotation_euler.x=.15
cube('Switch red pip',(.72,-.413,.950),(.012,.011,.003),red,.002)
lettering('Exit engraving','EXIT',(.72,-.545),.078,cream,font=industrial,z=.908)
cylinder('Lamp curved stem',(.77,-.31,.89),(.94,.45,1.50),.013,brass,24)
cylinder('Linen lamp shade',(.94,.45,1.45),(.94,.45,1.68),.245,shade,48,r2=.155)
cylinder('Shade bottom rim',(.94,.45,1.441),(.94,.45,1.453),.247,brass,48)
ellipsoid('Warm bulb',(.94,.45,1.45),(.045,.045,.053),amber)
line('Loose lamp cord',[(.82,-.41,.864),(1.03,-.57,.859),(1.08,-.72,.85),(1.28,-.78,.30)],.005,wire)
group('ExitProp',set(bpy.context.scene.objects)-before)

before=set(bpy.context.scene.objects)
cube('Options clipboard backing',(.16,-.04,.877),(.69,.94,.035),wood,.012)
cube('Options instruction paper',(.16,-.04,.899),(.62,.86,.006),paper,.002)
cube('Clipboard metal clip',(.16,.375,.921),(.24,.045,.025),brass,.008)
group('OptionsSheetProp',set(bpy.context.scene.objects)-before)

layout={
 'start':{'anchor':[-.60,.968,-.25],'min':[-.94,.85,-.48],'max':[-.26,1.0,-.04]},
 'options':{'anchor':[.52,1.057,-.22],'min':[.26,.87,-.54],'max':[.80,1.07,.06]},
 'creator':{'anchor':[-.535,.89,.425],'min':[-.87,.85,.20],'max':[-.19,.90,.64]},
 'exit':{'anchor':[.72,.955,.43],'min':[.48,.85,.25],'max':[.97,.99,.59]}}
data=SOURCE.parent/'data';data.mkdir(exist_ok=True)
(data/'menu_layout.json').write_text(json.dumps(layout,indent=2))
bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE/'nightstand_menu.blend'))
# Convert one curve at a time. Converting the whole selection drops the empty
# prop parents, which the runtime needs for physical press animations.
bpy.ops.object.select_all(action='DESELECT')
for obj in list(bpy.context.scene.objects):
    if obj.type not in {'CURVE','FONT'}:continue
    obj.select_set(True);bpy.context.view_layer.objects.active=obj
    bpy.ops.object.convert(target='MESH')
    bpy.context.object.select_set(False)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=str(SOURCE.parent/'models'/'nightstand_menu.glb'),export_format='GLB',use_selection=True,export_apply=True,export_yup=True,export_cameras=False,export_lights=False)
print('NIGHTSTAND: four original physical menu props, editable source and layout exported',flush=True)
