extends Node3D
## Original miniature stage sets. Costumes are attached to copies of the approved insect.
const FLY: PackedScene=preload("res://assets/models/mosquito.glb")
var camera: Camera3D
var sets: Array[Node3D]=[]
var cast: Array[Array]=[]
var baby: Node3D
var petals: MultiMeshInstance3D
var petal_seed: Array[Vector3]=[]
var current_act: int=-1
var current_progress: float=0.0
var ink:=make_material("392934")
var straw:=make_material("cfaa60")
var ivory:=make_material("fff0d6")
var red:=make_material("9f3e43")
var leaf:=make_material("63714c")

static func make_material(hex: String, glow: float=0.0) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new();m.albedo_color=Color(hex);m.roughness=.65
	if glow>0: m.emission_enabled=true;m.emission=Color(hex);m.emission_energy_multiplier=glow
	return m

func mesh(parent: Node3D, shape: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var n:=MeshInstance3D.new();n.mesh=shape;n.material_override=mat;n.position=pos;parent.add_child(n)
	return n

func box(parent: Node3D,pos: Vector3,size: Vector3,mat: Material) -> MeshInstance3D:
	var b:=BoxMesh.new();b.size=size;return mesh(parent,b,pos,mat)

func ball(parent: Node3D,pos: Vector3,size: Vector3,mat: Material) -> MeshInstance3D:
	var s:=SphereMesh.new();s.radial_segments=24;s.rings=12
	var n:=mesh(parent,s,pos,mat);n.scale=size;return n

func rod(parent: Node3D,a: Vector3,b: Vector3,radius: float,mat: Material) -> MeshInstance3D:
	var c:=CylinderMesh.new();c.top_radius=radius*.83;c.bottom_radius=radius;c.height=a.distance_to(b);c.radial_segments=12
	var n:=mesh(parent,c,(a+b)*.5,mat)
	n.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
	return n

func _ready() -> void:
	var env:=Environment.new();env.background_mode=Environment.BG_COLOR;env.background_color=Color("df9a83")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;env.ambient_light_color=Color("ffd3a2");env.ambient_light_energy=.60
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=1.12;env.glow_enabled=true;env.glow_intensity=.35;env.glow_hdr_threshold=1.25
	var world:=WorldEnvironment.new();world.environment=env;add_child(world)
	var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-35,-40,0);sun.light_color=Color("ffcf83");sun.light_energy=1.15;add_child(sun)
	var rim:=OmniLight3D.new();rim.position=Vector3(-2,2,-1);rim.light_color=Color("ffb8b0");rim.light_energy=2;rim.omni_range=8;add_child(rim)
	camera=Camera3D.new();camera.near=.02;camera.fov=38;add_child(camera);camera.current=true
	for i in range(4):
		var root:=Node3D.new();root.name=["Samurai","Wedding","Family","Papa"][i];add_child(root);sets.append(root);cast.append([])
		box(root,Vector3(0,-.08,0),Vector3(9,.1,6),make_material("a87562"))
	build_samurai();build_wedding();build_family(sets[2],2);build_family(sets[3],3)
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D
	var petal:=SphereMesh.new();petal.height=.12;petal.radius=.03;petal.radial_segments=6;petal.rings=4
	mm.mesh=petal;mm.instance_count=34
	petals=MultiMeshInstance3D.new();petals.multimesh=mm;petals.material_override=make_material("f8c7cd");add_child(petals)
	var rng:=RandomNumberGenerator.new();rng.seed=73194
	for i in range(34): petal_seed.append(Vector3(rng.randf_range(-3.8,3.8),rng.randf_range(0,4),rng.randf_range(-1.2,1.6)))
	update_story(0,false)

func actor(parent: Node3D,pos: Vector3,scale_value: float,index: int) -> Node3D:
	var pivot:=Node3D.new();pivot.position=pos;parent.add_child(pivot)
	var fly:=FLY.instantiate() as Node3D;fly.scale=Vector3.ONE*scale_value
	fly.rotation=Vector3(deg_to_rad(65),PI,0);pivot.add_child(fly);cast[index].append(pivot)
	for geometry in fly.find_children("*","GeometryInstance3D",true,false): geometry.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return pivot

func build_samurai() -> void:
	var root:=sets[0]
	rod(root,Vector3(-3,.58,.3),Vector3(2.9,.86,-.3),.12,ink)
	rod(root,Vector3(-1,.69,.11),Vector3(-1.7,1.25,.10),.065,ink)
	rod(root,Vector3(1.3,.80,-.12),Vector3(2,1.44,-.3),.06,ink)
	var moon:=ball(root,Vector3(.2,1.90,-1.4),Vector3(2.05,2.05,.13),make_material("ffe2a0",.60));moon.name="FullMoon"
	var hero:=actor(root,Vector3(0,1.02,0),2.9,0)
	var hat:=CylinderMesh.new();hat.top_radius=.015;hat.bottom_radius=.34;hat.height=.19;hat.radial_segments=36
	mesh(hero,hat,Vector3(0,.34,.065),straw)
	for i in range(18):
		var a: float=TAU*i/18
		rod(hero,Vector3(0,.435,.065),Vector3(cos(a)*.325,.25,.065+sin(a)*.325),.003,make_material("8e714b"))
	rod(hero,Vector3(.17,-.02,.12),Vector3(.53,-.20,.13),.017,ink)
	rod(hero,Vector3(.53,-.20,.13),Vector3(.66,-.27,.13),.022,straw)
	box(hero,Vector3(.52,-.19,.13),Vector3(.025,.11,.08),straw)

func blossom(parent: Node3D,pos: Vector3) -> void:
	for i in range(5):
		var a: float=TAU*i/5
		ball(parent,pos+Vector3(cos(a),sin(a),0)*.065,Vector3(.11,.08,.04),make_material("f7c3c5"))
	ball(parent,pos+Vector3(0,0,.025),Vector3(.04,.04,.04),straw)

func build_wedding() -> void:
	var root:=sets[1]
	for x in [-1.23,1.23]:
		rod(root,Vector3(x,0,-.55),Vector3(x,2.16,-.55),.09,red)
		for i in range(4): blossom(root,Vector3(x,1.0+i*.23,-.43))
	box(root,Vector3(0,1.69,-.55),Vector3(2.7,.12,.14),red)
	box(root,Vector3(0,2.11,-.55),Vector3(3.1,.18,.23),red)
	for x in [-1.6,1.6]: rod(root,Vector3(x,2.24,-.55),Vector3(x*.81,2.14,-.55),.075,red)
	actor(root,Vector3(-.37,.36,.18),2.5,1)
	var bride:=actor(root,Vector3(.37,.36,.18),2.5,1)
	var veil:=PrismMesh.new();veil.size=Vector3(.49,.40,.05)
	var cloth:=mesh(bride,veil,Vector3(0,.18,-.06),ivory);cloth.rotation.z=PI
	ball(bride,Vector3(-.08,.32,.12),Vector3(.15,.09,.06),ivory)
	ball(bride,Vector3(.08,.32,.12),Vector3(.15,.09,.06),ivory)
	for x in [-1.7,1.7]:
		rod(root,Vector3(x,0,.25),Vector3(x,.48,.25),.035,leaf);blossom(root,Vector3(x,.55,.25))

func build_family(root: Node3D,index: int) -> void:
	var parents: Array=[]
	for x in [-.56,.56]:
		var p:=actor(root,Vector3(x,.52,-.17),2.6,index);parents.append(p)
		p.rotation.z=-signf(x)*.14
	var cradle:=Node3D.new();root.add_child(cradle);cradle.position=Vector3(0,.19,.22)
	ball(cradle,Vector3.ZERO,Vector3(.82,.22,.50),leaf)
	ball(cradle,Vector3(0,.065,0),Vector3(.72,.15,.42),ivory)
	for i in range(12):
		var x: float=-.37+i*.067
		rod(cradle,Vector3(x,-.02,-.23),Vector3(x,.08,.23),.012,straw)
	for z in [-.23,.23]:
		rod(cradle,Vector3(-.39,.05,z),Vector3(.39,.05,z),.018,leaf)
	for x in [-.23,.23]: rod(cradle,Vector3(x,-.10,0),Vector3(x,-.19,0),.026,straw)
	var child:=Node3D.new();cradle.add_child(child);child.position=Vector3(0,.11,.02)
	ball(child,Vector3(0,0,-.07),Vector3(.17,.13,.31),make_material("d6b289"))
	ball(child,Vector3(0,.03,.11),Vector3(.20,.18,.16),make_material("d6b289"))
	for x in [-.053,.053]:
		ball(child,Vector3(x,.06,.178),Vector3(.069,.087,.037),ink)
		ball(child,Vector3(x-.012,.079,.198),Vector3(.022,.028,.012),ivory)
	if index==3: baby=child
	for x in [-1.4,1.4]:
		rod(root,Vector3(x,0,-.25),Vector3(x,1,-.25),.035,leaf)
		blossom(root,Vector3(x,1.05,-.20))

func update_story(t: float,reduced: bool) -> void:
	var act: int=0 if t<4.4 else (1 if t<8.8 else (2 if t<12.7 else 3))
	current_act=act
	var starts: Array[float]=[0,4.4,8.8,12.7]
	var lengths: Array[float]=[4.4,4.4,3.9,4.3]
	current_progress=clampf((t-starts[act])/lengths[act],0,1)
	for i in range(sets.size()): sets[i].visible=i==act
	var eyes:=Vector3(0,1.55,4.90);var target:=Vector3(0,1.46,0)
	if act==1: eyes=Vector3(0,1.40,5.0);target=Vector3(0,1.08,-.05)
	if act==2: eyes=Vector3(0,1.19,2.85);target=Vector3(0,.45,.05)
	if act==3: eyes=Vector3(.12,.67,1.24);target=Vector3(0,.36,.32)
	if not reduced:
		eyes=target+(eyes-target)*lerpf(1.06,.88,smoothstep(0,1,current_progress))
		eyes.x+=sin(current_progress*PI)*(.15 if act<2 else .045)
	camera.position=eyes;camera.look_at(target)
	if act==0 and not reduced:
		cast[0][0].rotation.z=sin(t*.8)*.025
	if act==1:
		for i in range(cast[1].size()): cast[1][i].rotation.z=sin(t*2.5)*.035+(-1 if i==0 else 1)*.10
	if act>=2:
		for i in range(cast[act].size()):
			cast[act][i].rotation.z=(-1 if i==0 else 1)*(.20+sin(t*1.5)*.025)
			cast[act][i].rotation.x=.14
	if baby!=null: baby.position.y=.11+(absf(sin((t-12.7)*3.0))*.032 if not reduced else 0)
	for i in range(petal_seed.size()):
		var p: Vector3=petal_seed[i]
		p.y=fposmod(p.y-t*.20,4.0);p.x+=sin(t*.7+i)*.20
		var b:=Basis.from_euler(Vector3(t*.4+i,t*.3,t*.6+i));b=b.scaled(Vector3(.65,1,.38))
		petals.multimesh.set_instance_transform(i,Transform3D(b,p))
