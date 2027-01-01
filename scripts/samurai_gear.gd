extends Node3D
## Three reusable mesh assemblies. Only three small rigid bodies ever detach.
const Batch=preload("res://scripts/prop_batch.gd")
var pieces: Array[Node3D]=[]
var debris: Array[RigidBody3D]=[]
var anger: MeshInstance3D
var aura: MeshInstance3D
var eye_glint: MeshInstance3D
var clock: float=0.0
var hp: int=4

func surface(color: String, metal: float=0.0) -> StandardMaterial3D:
	var material:=StandardMaterial3D.new();material.albedo_color=Color(color)
	material.metallic=metal;material.roughness=.38 if metal>0 else .78
	return material

func _ready() -> void:
	name="SamuraiGear"
	var straw:=surface("a77c40");var edge:=surface("dbc083");var plate:=surface("293d52",.45)
	var cord:=surface("b24b39");var steel:=surface("dfd6ad",.85);var pants:=surface("28364c")
	var hat:=Batch.new();hat.name="KasaHat";add_child(hat)
	hat.rod(Vector3(0,.045,-.06),Vector3(0,.081,-.06),.062,straw,0)
	for i in range(12):
		var a: float=i*TAU/12
		hat.rod(Vector3(sin(a)*.061,.046,-.06+cos(a)*.061),Vector3(0,.081,-.06),.0008,edge)
	hat.finish(2,false);pieces.append(hat)
	var armor:=Batch.new();armor.name="SamuraiArmorAndKatana";add_child(armor)
	for i in range(3): armor.box(Vector3(0,-.014+i*.019,.005),Vector3(.080,.015,.067),plate)
	for x in [-.043,.043]:
		armor.box(Vector3(x,.024,.008),Vector3(.028,.014,.076),plate,Vector3(0,0,x*4))
		armor.rod(Vector3(x,-.035,-.032),Vector3(x,.034,-.032),.002,cord)
	armor.rod(Vector3(-.055,-.012,-.06),Vector3(-.055,-.012,.13),.003,steel)
	armor.box(Vector3(-.055,-.012,-.045),Vector3(.025,.014,.005),steel)
	armor.rod(Vector3(-.055,-.012,-.089),Vector3(-.055,-.012,-.047),.005,cord)
	armor.finish(2,false);pieces.append(armor)
	var trousers:=Batch.new();trousers.name="SamuraiPants";add_child(trousers)
	for x in [-.018,.018]:
		trousers.box(Vector3(x,-.026,.077),Vector3(.034,.046,.075),pants,Vector3(0,x*4,0))
		for i in range(3): trousers.rod(Vector3(x-.01+i*.009,-.05,.045),Vector3(x-.01+i*.009,-.05,.109),.0007,plate)
	trousers.rod(Vector3(-.036,-.004,.045),Vector3(.036,-.004,.045),.003,cord)
	trousers.finish(2,false);pieces.append(trousers)
	anger=billboard(Vector2(.047,.047),preload("res://assets/icons/anger.svg"),Color("ff6b62"))
	anger.position=Vector3(.065,.09,-.05);anger.hide()
	var gradient:=GradientTexture2D.new();gradient.width=64;gradient.height=64
	gradient.fill=GradientTexture2D.FILL_RADIAL;gradient.fill_from=Vector2(.5,.5);gradient.fill_to=Vector2(1,.5)
	gradient.gradient=Gradient.new();gradient.gradient.set_color(0,Color(1,.12,.05,.28));gradient.gradient.set_color(1,Color(1,.05,.01,0))
	aura=billboard(Vector2(.32,.32),gradient,Color.WHITE);aura.hide()
	eye_glint=billboard(Vector2(.065,.065),gradient,Color(1,.25,.15));eye_glint.position=Vector3(0,.014,-.09);eye_glint.hide()

func billboard(size_value: Vector2, texture: Texture2D, color: Color) -> MeshInstance3D:
	var node:=MeshInstance3D.new();var mesh:=QuadMesh.new();mesh.size=size_value
	var material:=StandardMaterial3D.new();material.albedo_texture=texture;material.albedo_color=color
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED;material.no_depth_test=true
	mesh.material=material;node.mesh=mesh;node.layers=2;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node);return node

func update_state(delta: float, health: int, telegraph: bool) -> void:
	clock+=delta;hp=health
	anger.visible=hp<=2;aura.visible=hp<=2;eye_glint.visible=telegraph
	anger.scale=Vector3.ONE*(1+sin(clock*12)*.10)
	aura.scale=Vector3.ONE*(1+sin(clock*9)*.12)
	eye_glint.scale=Vector3.ONE*(.8+sin(clock*35)*.25)

func detach(index: int, world: Node3D) -> void:
	if index<0 or index>=pieces.size() or pieces[index].get_parent()!=self: return
	var part: Node3D=pieces[index]
	var transform_value: Transform3D=part.global_transform
	var body:=RigidBody3D.new();body.name="FallenSamuraiGear%d"%index
	body.mass=.035;body.collision_layer=2;body.collision_mask=1
	world.add_child(body);body.global_position=transform_value.origin
	part.reparent(body);part.global_transform=transform_value;part.visible=true
	var collision:=CollisionShape3D.new();var sphere:=SphereShape3D.new();sphere.radius=.025;collision.shape=sphere;body.add_child(collision)
	body.linear_velocity=Vector3(-.6 if index!=2 else 2.8,.9 if index==0 else .35,-.15)
	body.angular_velocity=Vector3(3,8,5) if index!=0 else Vector3(2,1,4)
	debris.append(body)

func reset() -> void:
	for part in pieces:
		if part.get_parent()!=self: part.reparent(self)
		part.transform=Transform3D.IDENTITY;part.visible=true
	for body in debris:
		if is_instance_valid(body): body.queue_free()
	debris.clear();hp=4;anger.hide();aura.hide();eye_glint.hide()
