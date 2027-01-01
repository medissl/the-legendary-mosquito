extends Node3D
const MODEL: PackedScene = preload("res://assets/models/nightstand_menu.glb")
const Visuals = preload("res://scripts/room_visuals.gd")
var layout: Dictionary
var props: Dictionary[String,Node3D] = {}
var bases: Dictionary[String,Vector3] = {}
var marks: Dictionary[String,Array] = {}
var clock_materials: Array[StandardMaterial3D] = []
var rims: Dictionary[String,ShaderMaterial] = {}
var prop_materials: Dictionary[String,Array] = {}
var rim_target: String=""
var buzz_labels: Array[Label3D] = []
var sheet: Node3D
var desk_page: Node3D
var focus_page: String = "menu"
var can_offset: float = 0.0
var lamp: SpotLight3D
var focus: SpotLight3D
var impact: OmniLight3D
var view_active: bool = false
var game_view: Transform3D
var game_fov: float = 58

func _ready() -> void:
	position = Vector3(0,0,12)
	var model := MODEL.instantiate() as Node3D
	add_child(model)
	Visuals.surfaces(model)
	for mesh in model.find_children("*","MeshInstance3D",true,false):
		for surface in range(mesh.mesh.get_surface_count()):
			var original: Material = mesh.mesh.surface_get_material(surface)
			if original.resource_name.to_lower().contains("clock phosphor"):
				clock_materials.append(mesh.get_surface_override_material(surface))
	layout = JSON.parse_string(FileAccess.get_file_as_string("res://assets/data/menu_layout.json"))
	for action in MenuDirector.ACTIONS:
		props[action] = model.find_child(action.capitalize()+"Prop",true,false) as Node3D
		bases[action] = props[action].position
		var rim := ShaderMaterial.new();rim.shader=preload("res://shaders/menu_target_rim.gdshader")
		rim.set_shader_parameter("strength",.38)
		rims[action]=rim
		var materials: Array=[]
		for mesh in props[action].find_children("*","MeshInstance3D",true,false):
			for surface_index in range(mesh.mesh.get_surface_count()):
				var m: Material=mesh.get_surface_override_material(surface_index)
				if m!=null: materials.append(m)
		prop_materials[action]=materials
	for item in model.find_children("*","MeshInstance3D",true,false):
		var title: String=str(item.name).to_lower()
		if title.contains("options wrapped label") or title.contains("start engraving"): item.hide()
	prop_label(props.options,"OPTIONS",Vector3(.53,1.064,-.25),.00085)
	prop_label(props.start,"START",Vector3(-.60,.976,-.135),.00075)
	sheet=model.find_child("OptionsSheetProp",true,false) as Node3D
	sheet.visible=false
	lamp = SpotLight3D.new()
	lamp.name="NightstandTungsten"
	lamp.position = Vector3(.94,1.42,-.45)
	lamp.light_color = Color("ffbf7b")
	lamp.light_energy = 3.2
	lamp.spot_range = 4.2;lamp.spot_angle=65
	lamp.shadow_enabled = true
	lamp.shadow_bias=.03
	add_child(lamp)
	lamp.look_at(global_position+Vector3(.35,.85,.05))
	var moon:=SpotLight3D.new();moon.name="NightstandMoonKey"
	moon.position=Vector3(-1.25,3.6,.8);moon.light_color=Color("6b9ac4");moon.light_energy=4.5
	moon.spot_range=6;moon.spot_angle=55;moon.spot_attenuation=1.2;moon.shadow_enabled=true;moon.shadow_bias=.03
	add_child(moon);moon.look_at(global_position+Vector3(0,.8,0))
	var fill := OmniLight3D.new()
	fill.position = Vector3(-1.2,2.7,1.2)
	fill.light_color = Color("9dc3e0")
	fill.light_energy = 1.1
	fill.omni_range = 5
	add_child(fill)
	var wall_fill:=OmniLight3D.new();wall_fill.name="SoftBedroomWallFill"
	wall_fill.position=Vector3(0,1.9,-1.3);wall_fill.light_color=Color("a6bdc9")
	wall_fill.light_energy=2;wall_fill.omni_range=4;wall_fill.shadow_enabled=false;add_child(wall_fill)
	var bounce:=OmniLight3D.new();bounce.name="LampShadeBounce"
	bounce.position=Vector3(.85,1.55,-.3);bounce.light_color=Color("ffd0a1")
	bounce.light_energy=.65;bounce.omni_range=3;bounce.shadow_enabled=false;add_child(bounce)
	focus = SpotLight3D.new()
	focus.light_color = Color("ffd2a0")
	focus.light_energy = .7
	focus.spot_range = 3.5
	focus.spot_angle = 13
	add_child(focus)
	impact = OmniLight3D.new()
	impact.light_color = Color("d86542")
	impact.omni_range = .55
	add_child(impact)
	for i in range(1):
		var label:=Label3D.new();label.text="bzz...";label.font_size=32
		label.pixel_size=.0018;label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate=Color("f5efe6");label.outline_modulate=Color("172933")
		label.outline_size=4;label.layers=2
		add_child(label);buzz_labels.append(label)
	for light in find_children("*","Light3D",true,false): light.layers=7;light.light_cull_mask=1
	visible = false

func prop_label(parent: Node3D,caption: String,p: Vector3,pixel: float) -> void:
	var label:=Label3D.new();label.name=caption+"ReadableLabel";label.text=caption;label.font_size=64
	var face:=SystemFont.new();face.font_names=PackedStringArray(["Bahnschrift","Arial"]);face.font_weight=700;label.font=face
	label.pixel_size=pixel;label.position=p;label.rotation=Vector3(-PI/2,atan2(.41,.30) if caption=="OPTIONS" else 0,0);label.layers=2
	label.modulate=Color("fff2d6");label.outline_modulate=Color("15222b");label.outline_size=6;parent.add_child(label)

func set_view(camera: Camera3D, enabled: bool, page: String="menu", delta: float=.016) -> void:
	var entering: bool=enabled and not view_active
	if entering:
		game_view = camera.global_transform
		game_fov = camera.fov
	if not enabled and view_active:
		camera.global_transform = game_view
		camera.fov = game_fov
	view_active=enabled;visible=enabled;focus_page=page
	if not enabled: return
	var target: Vector3=position+Vector3(0,.87,0)
	var eye: Vector3=position+Vector3(0,3.25,2.25)
	var fov: float=41
	if page=="options": target=position+Vector3(.16,.908,.04);eye=target+Vector3(0,1.25,.52);fov=38
	elif page=="creator": target=position+Vector3(-.535,.894,.425);eye=target+Vector3(0,.78,.62);fov=38
	var desired:=Transform3D(Basis.looking_at(target-eye,Vector3.UP),eye)
	var weight: float=1.0 if entering else 1.0-exp(-delta*9)
	camera.global_transform=camera.global_transform.interpolate_with(desired,weight)
	camera.fov=lerpf(camera.fov,fov,weight)
	sheet.visible=page=="options"

func anchor(action: String) -> Vector3:
	var p: Array = layout[action].anchor
	return props[action].to_global(Vector3(p[0],p[1],p[2]))

func target_point(action: String) -> Vector3:
	return anchor(action) if action in MenuDirector.ACTIONS else desk_page.anchor(action)

func update_layout(camera: Camera3D, size: Vector2) -> void:
	if not view_active: return
	for action in MenuDirector.ACTIONS:
		var lo := Vector2(INF,INF)
		var hi := Vector2(-INF,-INF)
		var box: Dictionary = layout[action]
		for x in [box.min[0],box.max[0]]:
			for y in [box.min[1],box.max[1]]:
				for z in [box.min[2],box.max[2]]:
					var screen: Vector2 = camera.unproject_position(props[action].to_global(Vector3(x,y,z)))
					lo = lo.min(screen)
					hi = hi.max(screen)
		MenuDirector.prop_rects[action] = Rect2((lo-Vector2(8,8))/size,(hi-lo+Vector2(16,16))/size)
		MenuDirector.prop_anchors[action] = camera.unproject_position(anchor(action))/size

func hover_world(camera: Camera3D, uv: Vector2, size: Vector2) -> Vector3:
	var point = Plane(Vector3.UP,1.15).intersects_ray(camera.project_ray_origin(uv*size),camera.project_ray_normal(uv*size))
	if point is Vector3 and point.distance_to(camera.global_position)<6 and point.distance_to(camera.global_position)>2: return point
	return camera.project_position(uv*size,3.2)

func update_scene(menu: MenuDirector, reduced: bool, pointer: Vector2, viewport: Vector2, delta: float=.016) -> void:
	if not view_active: return
	impact.light_energy = 1.0*exp(-menu.clock*18) if menu.stage==MenuDirector.Stage.SWAT else 0.0
	if menu.stage==MenuDirector.Stage.SWAT: impact.global_position = target_point(menu.selected)+Vector3(0,.15,0)
	var active: String = menu.landing_action if menu.landed else ""
	if active!=rim_target:
		for action in props:
			for m in prop_materials[action]: m.next_pass=rims[action] if action==active else null
		rim_target=active
	focus.visible = not active.is_empty() and not menu.is_busy()
	if focus.visible:
		focus.global_position = target_point(active)+Vector3(0,2.0,.3)
		focus.look_at(target_point(active),Vector3.FORWARD)
	can_offset=move_toward(can_offset,.34 if focus_page=="options" else 0.0,delta*.8)
	for i in range(buzz_labels.size()):
		var label: Label3D=buzz_labels[i]
		label.visible=focus.visible and not reduced and menu.route_clock>1.10 and menu.route_clock<1.55
		if label.visible:
			var puff: float=(menu.route_clock-1.10)/.45
			label.global_position=target_point(active)+Vector3(.025,.065+puff*.035,0)
			label.modulate.a=sin(puff*PI)*.40
			label.pixel_size=.0013*(.46 if focus_page!="menu" else 1.0)
	for action in props:
		var hit: bool = menu.selected==action and menu.stage==MenuDirector.Stage.SWAT
		props[action].position = bases[action]
		if action=="options": props[action].position.x+=can_offset
		props[action].rotation.z = sin(menu.clock*44)*.0035 if action==active and not reduced else 0.0
		props[action].scale = Vector3.ONE
		if hit:
			var impulse: float = exp(-menu.clock*13)
			props[action].position.y -= .012*impulse
			props[action].scale *= 1.0-.025*impulse
		var records: Array=menu.residue.get(action,[])
		while records.size()>marks.get(action,[]).size() and (not hit or menu.clock>.10):
			add_mark(action,records[marks.get(action,[]).size()])
	for m in clock_materials: m.emission_energy_multiplier=1.7*(.94+.06*sin(menu.clock*2))
	lamp.light_energy = 3.2*(1.0-smoothstep(.16,.42,menu.clock)) if menu.selected=="exit" and menu.is_busy() else 3.2

func add_mark(action: String, record: Dictionary) -> void:
	var mark := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = Vector2(.045,.040) if action!="exit" else Vector2(.027,.024)
	mark.mesh = plane
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/menu_splat.gdshader")
	material.set_shader_parameter("seed",float(record.id))
	mark.material_override = material
	props[action].add_child(mark)
	var p: Array=layout[action].anchor
	var local:=Vector3(p[0],p[1],p[2])
	var offset: Vector2=record.offset
	var normal:=Vector3.UP
	if action=="options":
		var cross: float=offset.y*.034
		local+=Vector3(.59,0,-.807)*offset.x*.15+Vector3(.807,0,.59)*cross
		local.y=.959+sqrt(maxf(.001,.096*.096-cross*cross))
		normal=(Vector3(.807,0,.59)*(cross/.096)+Vector3.UP*sqrt(1-pow(cross/.096,2))).normalized()
	else:
		var span:=Vector2(.15,.08) if action!="exit" else Vector2(.025,.015)
		local+=Vector3(offset.x*span.x,0,offset.y*span.y)
	mark.position=local+normal*.0015
	mark.basis=Basis.looking_at(-normal,Vector3.FORWARD)
	mark.rotate_object_local(Vector3(0,0,1),record.angle)
	var collection: Array=marks.get(action,[]);collection.append(mark);marks[action]=collection
