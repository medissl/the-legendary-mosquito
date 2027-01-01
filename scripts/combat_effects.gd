extends Node3D
## Fixed pools: four wind rings, four slash arcs, three echoes and two smoke bursts.
var camera: Camera3D
var insect: Node3D
var rings: Array[Dictionary]=[]
var slashes: Array[Dictionary]=[]
var echoes: Array[Dictionary]=[]
var sparks: Array[GPUParticles3D]=[]
var smoke: Array[GPUParticles3D]=[]
var steam: GPUParticles3D
var audio: AudioStreamPlayer
var sounds: Dictionary={}
var word: Label
var word_age: float=10.0
var clock: float=0.0
var reduced_motion: bool=false

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	for i in range(4):
		rings.append(make_ring(false));slashes.append(make_ring(true))
	for i in range(3):
		var ghost:=Node3D.new();ghost.name="PooledDashEcho%d"%i;add_child(ghost);ghost.hide()
		var material:=ShaderMaterial.new();material.shader=preload("res://shaders/dodge_echo.gdshader")
		var sources: Array[MeshInstance3D]=[];var copies: Array[MeshInstance3D]=[]
		for item in insect.find_children("*","MeshInstance3D",true,false):
			if item.get_parent().name=="SamuraiGear": continue # billboards are not silhouettes
			var copy:=MeshInstance3D.new();copy.mesh=item.mesh;copy.material_override=material
			copy.layers=2;copy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ghost.add_child(copy);copies.append(copy);sources.append(item)
		echoes.append({"node":ghost,"material":material,"sources":sources,"copies":copies,"age":1.0})
		sparks.append(make_particles(25,false));
	for i in range(2): smoke.append(make_particles(24,true))
	steam=make_particles(12,true);steam.lifetime=.45
	audio=AudioStreamPlayer.new();audio.max_polyphony=6;audio.volume_db=-9;add_child(audio)
	for file in ["samurai_shing","armor_clatter","pants_boing"]: sounds[file]=load("res://assets/audio/"+file+".wav")
	var layer:=CanvasLayer.new();layer.layer=6;add_child(layer)
	word=Label.new();word.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var font:=SystemFont.new();font.font_names=PackedStringArray(["Impact","Arial Black"])
	word.add_theme_font_override("font",font);word.add_theme_font_size_override("font_size",48)
	word.add_theme_constant_override("outline_size",7);word.add_theme_color_override("font_outline_color",Color("142735"))
	layer.add_child(word);word.hide()

func make_ring(crescent: bool) -> Dictionary:
	var node:=MeshInstance3D.new();var mesh:=QuadMesh.new();mesh.size=Vector2.ONE
	var material:=ShaderMaterial.new();material.shader=preload("res://shaders/combat_ring.gdshader")
	material.set_shader_parameter("crescent",crescent)
	material.set_shader_parameter("tint",Color("ffe66d") if crescent else Color(.65,.83,1,.42))
	node.mesh=mesh;node.material_override=material;node.layers=2
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(node);node.hide()
	return {"node":node,"material":material,"age":1.0,"duration":.18 if crescent else .20}

func make_particles(amount_value: int, smoky: bool) -> GPUParticles3D:
	var particles:=GPUParticles3D.new();particles.amount=amount_value;particles.lifetime=.5 if smoky else .25
	particles.one_shot=true;particles.explosiveness=1;particles.emitting=false;particles.layers=2
	particles.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.visibility_aabb=AABB(Vector3(-2,-2,-2),Vector3(4,4,4))
	var process:=ParticleProcessMaterial.new();process.direction=Vector3(0,1,0);process.spread=170
	process.initial_velocity_min=.1 if smoky else .35;process.initial_velocity_max=.25 if smoky else 1.3
	process.gravity=Vector3(0,.12,0) if smoky else Vector3(0,-2,0)
	process.scale_min=.012 if smoky else .002;process.scale_max=.032 if smoky else .006
	var fade:=GradientTexture1D.new();fade.gradient=Gradient.new()
	fade.gradient.set_color(0,Color(.8,.87,.95,.5) if smoky else Color(1,.88,.35,1));fade.gradient.set_color(1,Color(1,.6,.1,0))
	process.color_ramp=fade;particles.process_material=process
	var shape: Mesh=SphereMesh.new() if smoky else BoxMesh.new()
	if shape is SphereMesh: shape.radial_segments=8;shape.rings=4
	else: shape.size=Vector3(.22,1,.22)
	var material:=StandardMaterial3D.new();material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo=true;material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	shape.material=material;particles.draw_pass_1=shape;add_child(particles)
	return particles

func activate_ring(pool: Array[Dictionary], point: Vector3) -> void:
	if reduced_motion: return
	for item in pool:
		if item.age<item.duration: continue
		item.age=0.0;item.node.global_transform=Transform3D(camera.global_basis,point)
		item.node.show();return

func clap(point: Vector3) -> void: activate_ring(rings,point)

func parry(point: Vector3) -> void:
	activate_ring(slashes,point);play_sound("samurai_shing")
	if not reduced_motion: burst(sparks,point)

func burst(pool: Array[GPUParticles3D], point: Vector3) -> void:
	for particles in pool:
		if particles.emitting: continue
		particles.global_position=point;particles.restart();particles.emitting=true;return

func impact(text_value: String, point: Vector2, armor_piece: int=-1) -> void:
	word.text=text_value;word.reset_size();word.pivot_offset=word.size*.5
	word.position=(point-word.size*.5+Vector2(0,-65)).clamp(Vector2(8,8),get_viewport().get_visible_rect().size-word.size-Vector2(8,8))
	word.rotation=-.12;word_age=0;word.show()
	word.add_theme_color_override("font_color",Color("ffe66d") if armor_piece>=0 else Color("fff8e8"))
	if armor_piece==1:
		burst(smoke,insect.global_position);play_sound("armor_clatter")
	elif armor_piece==2: play_sound("pants_boing")

func play_sound(key: String) -> void:
	audio.stream=sounds[key];audio.play()

func echo(phase: int) -> Node3D:
	if reduced_motion: return null
	for item in echoes:
		if item.age<.22: continue
		item.age=0.0;item.material.set_shader_parameter("opacity",.34)
		item.material.set_shader_parameter("tint",Color("f23f4a") if phase>=3 else Color("52dafa"))
		for i in range(item.sources.size()):
			var source: MeshInstance3D=item.sources[i];var copy: MeshInstance3D=item.copies[i]
			copy.visible=insect.is_ancestor_of(source) and source.is_visible_in_tree()
			if copy.visible: copy.global_transform=source.global_transform
		item.node.show();return item.node
	return null

func reset() -> void:
	for pool in [rings,slashes,echoes]:
		for item in pool: item.age=1.0;item.node.hide()
	for pool in [sparks,smoke]:
		for particles in pool: particles.emitting=false
	steam.emitting=false;word_age=10;word.hide()

func _process(delta: float) -> void:
	clock+=delta;word_age+=delta
	if word_age<.3:
		word.scale=Vector2.ONE*(1+.22*sin(clampf(word_age/.13,0,1)*PI))
		word.modulate.a=1-smoothstep(.15,.3,word_age)
	else: word.hide()
	for pool in [rings,slashes]:
		for item in pool:
			item.age+=delta
			var t: float=clampf(item.age/item.duration,0,1)
			item.node.visible=t<1
			if t<1:
				item.material.set_shader_parameter("progress",t)
				item.node.scale=Vector3.ONE*lerpf(.06,.65,1-pow(1-t,2))
	for item in echoes:
		item.age+=delta;item.node.visible=item.age<.22
		if item.age<.22: item.material.set_shader_parameter("opacity",.34*(1-item.age/.22))
