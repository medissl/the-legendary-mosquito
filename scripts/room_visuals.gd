extends RefCounted
## Authored surfaces, real practical lights, rain and a restrained photographic finish.

static func texture_set(mat: StandardMaterial3D, family: String, tiling: Vector3, color: bool = false) -> void:
	if color:
		mat.albedo_texture = load("res://assets/textures/%s_color.png" % family)
	mat.normal_enabled = true
	mat.normal_texture = load("res://assets/textures/%s_normal.png" % family)
	mat.normal_scale = .16 if family == "skin" else (.12 if family == "plaster" or family == "walnut" else .24)
	mat.roughness_texture = load("res://assets/textures/%s_rough.png" % family)
	mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	mat.uv1_scale = tiling
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

static func surfaces(root: Node3D, hands: bool = false) -> void:
	if hands:
		hand_surfaces(root)
		return
	for item in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = item as MeshInstance3D
		for surface in range(mesh.mesh.get_surface_count()):
			var original: Material = mesh.mesh.surface_get_material(surface)
			if not original is StandardMaterial3D: continue
			var mat: StandardMaterial3D = original.duplicate()
			var title: String = original.resource_name.to_lower()
			if title.contains("skin /"):
				texture_set(mat,"skin",Vector3(1,1,1),true)
				mat.albedo_color = Color(.92,.86,.80)
				mat.roughness = .85
				mat.subsurf_scatter_enabled = false
				mat.subsurf_scatter_strength = .12
				mat.subsurf_scatter_skin_mode = true
			elif title.contains("natural nail"):
				mat.roughness = .52
				mat.metallic_specular = .16
			elif title.contains("walnut") or title.contains("floorboard"):
				texture_set(mat,"walnut",Vector3(1,2,1),true)
				mat.albedo_color = Color(.74,.65,.55) if title.contains("walnut") else Color(.42,.41,.39)
				mat.roughness = .86
			elif title.contains("walls") or title.contains("ceiling"):
				texture_set(mat,"plaster",Vector3(5,4,1))
			elif title.contains("linen") or title.contains("cotton") or title.contains("rug") or title.contains("book blue") or title.contains("upholstery"):
				texture_set(mat,"linen",Vector3(3,3,1))
				mat.roughness = .98
			elif title.contains("paper"):
				texture_set(mat,"paper",Vector3.ONE)
			elif title.contains("laptop illuminated"):
				mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				mat.albedo_color = Color("173b43")
				mat.emission_enabled = false
			elif title.contains("anodized") or title.contains("brass"):
				mat.roughness = .34
				mat.metallic_specular = .5
			mesh.set_surface_override_material(surface,mat)
		if hands: mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func hand_surfaces(root: Node3D) -> void:
	for item in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = item as MeshInstance3D
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for surface in range(mesh.mesh.get_surface_count()):
			var original: Material = mesh.mesh.surface_get_material(surface)
			var title: String = original.resource_name.to_lower()
			var material := ShaderMaterial.new()
			if title.contains("nail"):
				material.shader = load("res://shaders/hand_nail.gdshader")
				material.set_shader_parameter("albedo_map",load("res://assets/textures/hand_nail_color.png"))
				material.set_shader_parameter("normal_map",load("res://assets/textures/hand_nail_normal.png"))
				material.set_shader_parameter("roughness_map",load("res://assets/textures/hand_nail_rough.png"))
			elif title.contains("vellus"):
				material.shader = load("res://shaders/hand_hair.gdshader")
			else:
				material.shader = load("res://shaders/hand_skin.gdshader")
				material.set_shader_parameter("albedo_map",load("res://assets/textures/hand_skin_color.png"))
				material.set_shader_parameter("normal_map",load("res://assets/textures/hand_skin_normal.png"))
				material.set_shader_parameter("roughness_map",load("res://assets/textures/hand_skin_rough.png"))
			mesh.set_surface_override_material(surface,material)

static func lighting(root: Node3D) -> Environment:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("071221")
	sky_mat.sky_horizon_color = Color("233847")
	sky_mat.ground_bottom_color = Color("0c1419")
	sky_mat.ground_horizon_color = Color("233847")
	sky_mat.sky_energy_multiplier = .5
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("7c99ab")
	env.ambient_light_energy = .48
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.20
	env.ssao_enabled = RenderingServer.get_current_rendering_method() == "forward_plus"
	env.ssao_radius = .30
	env.ssao_intensity = 1.35
	env.ssao_power = 1.3
	env.ssao_detail = .35
	env.glow_enabled = true
	env.glow_intensity = .30
	env.glow_strength = .75
	env.glow_hdr_threshold = 1.4
	env.fog_enabled = true
	env.fog_light_color = Color("28404c")
	env.fog_density = .004
	env.fog_sky_affect = .7
	var world := WorldEnvironment.new()
	world.environment = env
	root.add_child(world)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-22,-28,0)
	moon.light_color = Color("8da9c9")
	moon.light_energy = .32
	moon.light_angular_distance = 1.5
	moon.shadow_enabled = false
	moon.directional_shadow_max_distance = 16
	root.add_child(moon)
	var lamp := SpotLight3D.new()
	lamp.position = Vector3(-.84,1.445,-1.84)
	lamp.rotation_degrees = Vector3(-74,0,0)
	lamp.light_color = Color("ffbd76")
	lamp.light_energy = 3.0
	lamp.spot_range = 4
	lamp.spot_angle = 76
	lamp.spot_attenuation = .5
	lamp.light_size = .10
	lamp.shadow_enabled = true
	lamp.shadow_blur = 2
	root.add_child(lamp)
	for setup in [
		[Vector3(-.8,1.18,-1.5),Color("ffb569"),.65,3.0],
		[Vector3(-1.5,1.9,-3.2),Color("8da8c4"),.85,4.2],
		[Vector3(.2,2.5,2.4),Color("ffe5ce"),1.2,2.8],
		[Vector3(-1.6,1.4,1.2),Color("a0b5c7"),.24,2.4]]:
		var light := OmniLight3D.new()
		light.position = setup[0]
		light.light_color = setup[1]
		light.light_energy = setup[2]
		light.omni_range = setup[3]
		root.add_child(light)
	var probe := ReflectionProbe.new()
	probe.position = Vector3(0,1.6,-.8)
	probe.size = Vector3(6.5,3.0,6.2)
	probe.interior = true
	probe.box_projection = true
	probe.intensity = .55
	probe.cull_mask = 1
	probe.max_distance = 10
	root.add_child(probe)
	# Both the room camera and the foreground actor camera must see the light instances.
	for light in root.find_children("*", "Light3D", true, false):
		(light as Light3D).layers = 7
	return env

static func rain(root: Node3D) -> void:
	var rain := GPUParticles3D.new()
	rain.name = "RainBeyondWindow"
	rain.amount = 160
	rain.lifetime = 1.3
	rain.visibility_aabb = AABB(Vector3(-3,-3,-10),Vector3(5,10,8))
	rain.position = Vector3(-1.5,4.2,-6.2)
	var material := ParticleProcessMaterial.new()
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	material.emission_box_extents = Vector3(1.8,.4,2.0)
	material.direction = Vector3(.12,-1,0)
	material.spread = 3
	material.initial_velocity_min = 4.4
	material.initial_velocity_max = 6.0
	material.gravity = Vector3(0,-2,0)
	material.scale_min = .6
	material.scale_max = 1
	rain.process_material = material
	var mesh := QuadMesh.new()
	mesh.size = Vector2(.006,.16)
	var surface := StandardMaterial3D.new()
	surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.albedo_color = Color(.44,.59,.70,.22)
	surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	surface.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mesh.material = surface
	rain.draw_pass_1 = mesh
	root.add_child(rain)
