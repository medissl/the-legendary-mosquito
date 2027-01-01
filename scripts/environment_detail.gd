extends Node3D
const Batch=preload("res://scripts/prop_batch.gd")
var batch: Node3D
var game: Node
var clock_text: String="9:00 PM"
static func material(hex: String,roughness: float=.8,metallic: float=0) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new();m.albedo_color=Color(hex);m.roughness=roughness;m.metallic=metallic;return m
func _ready() -> void:
	name="LivedInBedroom"
	batch=Batch.new();add_child(batch)
	var wood:=material("31231f",.45);var brass:=material("92714b",.28,.85)
	wood.normal_enabled=true;wood.normal_texture=preload("res://scripts/room_visuals.gd").noise_map("wood",true);wood.normal_scale=.08
	var cream:=material("e0d0ad",.92);var black:=material("15202b",.75);var pink:=material("d4a08b")
	var leaf:=material("314f3a",.85);var linen:=material("7b9694",.92)
	# Baseboards and crown molding: every existing side/back wall is framed.
	for x in [-3.32,3.32]:
		batch.box(Vector3(x,.065,-.5),Vector3(.06,.13,6.8),wood)
		batch.box(Vector3(x,3.00,-.5),Vector3(.10,.09,6.8),wood)
	batch.box(Vector3(0,.065,-3.91),Vector3(6.6,.13,.07),wood)
	batch.box(Vector3(0,3.00,-3.91),Vector3(6.6,.10,.11),wood)
	# Loose charging coil and connected power outlet. Long arcs, not straight placeholder wires.
	var previous:=Vector3(.65,.842,-1.67)
	for i in range(65):
		var angle: float=TAU*2.4*i/64
		var point:=Vector3(.68+cos(angle)*.115,.842,-1.6+sin(angle)*.078)
		if i>0: batch.rod(previous,point,.0035,black)
		previous=point
	batch.rod(previous,Vector3(.43,.842,-1.43),.0035,black)
	batch.box(Vector3(.41,.846,-1.43),Vector3(.045,.012,.024),brass)
	batch.box(Vector3(1.43,.25,-3.865),Vector3(.12,.17,.025),cream)
	for x in [1.412,1.45]: batch.box(Vector3(x,.27,-3.846),Vector3(.008,.026,.008),black)
	batch.box(Vector3(1.43,.22,-3.83),Vector3(.055,.046,.04),black)
	batch.rod(Vector3(1.43,.20,-3.82),Vector3(1.43,.08,-2.0),.006,black)
	batch.rod(Vector3(1.43,.08,-2),Vector3(1.1,.82,-1.90),.006,black)
	# Pen cup with angled individual writing tools, bezel notes, water and tissues.
	batch.rod(Vector3(.94,.83,-1.74),Vector3(.94,.99,-1.74),.055,brass)
	for i in range(5):
		var a: float=i*2.4
		batch.rod(Vector3(.94+cos(a)*.025,.90,-1.74+sin(a)*.025),Vector3(.94+cos(a)*.045,1.11+i*.009,-1.74+sin(a)*.04),.0045,black if i%2==0 else pink)
	for p in [Vector3(.38,1.03,-1.934),Vector3(-.20,.84,-1.36)]: batch.box(p,Vector3(.09,.075,.003),material("e5c879"),Vector3(0,0,.06))
	var bottle:=material("69939a",.12,.1);bottle.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;bottle.albedo_color.a=.45
	batch.rod(Vector3(1.16,.84,-1.62),Vector3(1.16,1.07,-1.62),.043,bottle)
	batch.rod(Vector3(1.16,1.07,-1.62),Vector3(1.16,1.12,-1.62),.022,cream)
	batch.rod(Vector3(1.16,.845,-1.62),Vector3(1.16,.95,-1.62),.037,material("3d727f",.12,.1))
	for i in range(3): batch.ball(Vector3(.58+i*.075,.854,-1.28),Vector3(.055,.025,.045),cream)
	# Framed polaroid collage beside the existing artwork.
	for i in range(3):
		var p:=Vector3(1.12+i*.18,1.92+(i%2)*.17,-3.84)
		batch.box(p,Vector3(.17,.22,.014),wood,Vector3(0,0,(i-1)*.08))
		batch.box(p+Vector3(0,0,.012),Vector3(.145,.194,.004),cream)
		batch.box(p+Vector3(0,.02,.016),Vector3(.116,.125,.002),pink if i==1 else linen)
	# Curtain hardware and a thin reflective pane in the real window opening.
	batch.rod(Vector3(-2.15,2.59,-3.72),Vector3(.25,2.59,-3.72),.017,brass)
	for side in [-2.02,.12]:
		for i in range(4):
			var torus:=TorusMesh.new();torus.inner_radius=.022;torus.outer_radius=.03;torus.rings=12;torus.ring_segments=6
			batch.mesh(torus,Vector3(side+i*.033,2.56,-3.72),brass,Vector3.ONE,Vector3(PI/2,0,0))
	# Frustrated paper basket and soft slippers.
	batch.rod(Vector3(1.43,.03,-1.25),Vector3(1.43,.40,-1.25),.15,black,.19)
	batch.rod(Vector3(1.43,.38,-1.25),Vector3(1.43,.405,-1.25),.175,wood)
	for i in range(6):
		var a: float=i*2.4;batch.ball(Vector3(1.43+cos(a)*.1,.39+(i%2)*.03,-1.25+sin(a)*.1),Vector3(.09,.065,.08),cream)
	for x in [-1.80,-1.49]:
		batch.ball(Vector3(x,.041,.59),Vector3(.19,.055,.35),black)
		batch.ball(Vector3(x,.075,.51),Vector3(.19,.10,.18),linen)
	# Tall corner plant: branch skeleton and layered, oriented leaves.
	batch.rod(Vector3(2.76,.02,-2.9),Vector3(2.76,.44,-2.9),.20,material("8c5340"),.25)
	for i in range(13):
		var a: float=i*2.399;var y: float=.5+i*.066
		var end:=Vector3(2.76+cos(a)*.30,y+.12,-2.9+sin(a)*.25)
		batch.rod(Vector3(2.76,.42,-2.9),end,.009,wood)
		var l:=SphereMesh.new();l.radial_segments=12;l.rings=6
		batch.mesh(l,end,leaf,Vector3(.16,.025,.35),Vector3(.4,a,.2))
	# Small physical desk clock, distinct from the HUD.
	batch.box(Vector3(-1.10,.88,-1.34),Vector3(.27,.105,.09),black)
	var digits:=Label3D.new();digits.name="BedsideDigitalClock";digits.text="9:00 PM";digits.font_size=42;digits.pixel_size=.00065
	digits.modulate=Color("f4a261");digits.position=Vector3(-1.10,.887,-1.29);add_child(digits)
	batch.finish()
	build_glass()
	build_dust()
	var stars:=MultiMeshInstance3D.new();var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D
	var dot:=SphereMesh.new();dot.radius=.012;dot.height=.024;dot.radial_segments=4;dot.rings=3
	mm.mesh=dot;mm.instance_count=32;stars.multimesh=mm
	var m:=material("a2b8c9");m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;stars.material_override=m
	stars.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rng:=RandomNumberGenerator.new();rng.seed=761
	for i in range(32): mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(rng.randf_range(-4,2),rng.randf_range(2.8,3.8),-12)))
	add_child(stars)
func _process(_delta: float) -> void:
	var clock: Label3D=get_node("BedsideDigitalClock")
	var value: String=game.condition.clock_text() if is_instance_valid(game) else clock_text
	if clock.text!=value: clock.text=value
func build_glass() -> void:
	var glass:=material("1c3446",.08,.1);glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;glass.albedo_color.a=.10
	var pane:=MeshInstance3D.new();var quad:=QuadMesh.new();quad.size=Vector2(1.64,1.48);pane.mesh=quad;pane.material_override=glass
	pane.position=Vector3(-.98,1.84,-3.94);pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(pane)
	var glint:=MeshInstance3D.new();var q:=QuadMesh.new();q.size=Vector2(.49,.65);glint.mesh=q;glint.material_override=glass
	glint.position=Vector3(.9,1.85,-3.825);glint.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(glint)
func build_dust() -> void:
	var dust:=GPUParticles3D.new();dust.name="MoonlitDust";dust.amount=64;dust.lifetime=12;dust.preprocess=6
	dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dust.position=Vector3(-.7,1.65,-1.4);dust.visibility_aabb=AABB(Vector3(-2,-2,-3),Vector3(4,4,6))
	var process:=ParticleProcessMaterial.new();process.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX;process.emission_box_extents=Vector3(.8,.9,1.5)
	process.direction=Vector3(.1,1,.2);process.spread=180;process.initial_velocity_min=.012;process.initial_velocity_max=.035;process.gravity=Vector3.ZERO
	process.scale_min=.45;process.scale_max=1.1;dust.process_material=process
	var mesh:=SphereMesh.new();mesh.radius=.002;mesh.height=.004;mesh.radial_segments=4;mesh.rings=3
	var m:=material("b8d1e3");m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;m.albedo_color.a=.28
	mesh.material=m;dust.draw_pass_1=mesh;add_child(dust)
