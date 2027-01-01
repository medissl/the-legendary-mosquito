extends RefCounted
## Authored surfaces, real practical lights, rain and a restrained photographic finish.
static var procedural_maps: Dictionary={}
static func noise_map(family: String,normal: bool=false) -> NoiseTexture2D:
	var key: String=family+("_normal" if normal else "_rough")
	if procedural_maps.has(key): return procedural_maps[key]
	var noise:=FastNoiseLite.new();noise.seed=73194;noise.frequency=.025 if family=="wood" else .10
	noise.fractal_octaves=3
	var texture:=NoiseTexture2D.new();texture.width=256;texture.height=256;texture.seamless=true;texture.noise=noise
	texture.as_normal_map=normal;texture.bump_strength=.18
	if not normal:
		var ramp:=Gradient.new();ramp.set_color(0,Color(.25,.25,.25));ramp.set_color(1,Color(.55,.55,.55));texture.color_ramp=ramp
	procedural_maps[key]=texture;return texture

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
	var meshes: Array[Node]=root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D: meshes.push_front(root)
	for item in meshes:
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
			elif title.contains("walnut") or title.contains("floorboard") or title.contains("oak floor"):
				texture_set(mat,"walnut",Vector3(1,2,1),true)
				mat.albedo_color = Color(.74,.65,.55) if title.contains("walnut") else Color(.42,.41,.39)
				mat.roughness = 1.0;mat.roughness_texture=noise_map("wood");mat.normal_texture=noise_map("wood",true)
				mat.normal_scale=.10;mat.uv1_scale=Vector3(.65,10,1)
			elif title.contains("walls") or title.contains("ceiling") or title.contains("plaster"):
				texture_set(mat,"plaster",Vector3(5,4,1))
				mat.albedo_color=Color("1e3a4c");mat.roughness=.88;mat.normal_texture=noise_map("plaster",true);mat.normal_scale=.10
			elif title.contains("linen") or title.contains("cotton") or title.contains("rug") or title.contains("book blue") or title.contains("upholstery"):
				texture_set(mat,"linen",Vector3(3,3,1))
				mat.roughness = .92;mat.normal_texture=noise_map("weave",true);mat.normal_scale=.22
				mat.rim_enabled=true;mat.rim=.15;mat.rim_tint=.25
			elif title.contains("paper"):
				texture_set(mat,"paper",Vector3.ONE)
			elif title.contains("laptop illuminated"):
				mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
				mat.albedo_color = Color("173b43")
				mat.emission_enabled = true;mat.emission=Color("4cc9f0");mat.emission_energy_multiplier=.45
			elif title.contains("anodized") or title.contains("brass"):
				mat.roughness = .28;mat.metallic=.85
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
	env.ambient_light_color = Color("1e3250")
	env.ambient_light_energy = .55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.05
	env.tonemap_white = 6.0
	env.ssao_enabled = RenderingServer.get_current_rendering_method() == "forward_plus"
	env.ssao_radius = .8
	env.ssao_intensity = 2.2
	env.ssao_power = 1.3
	env.ssao_detail = .5
	env.glow_enabled = RenderingServer.get_current_rendering_method()!="gl_compatibility"
	env.glow_intensity = .6
	env.glow_bloom = .15
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.glow_strength = .75
	env.glow_hdr_threshold = 1.1
	env.volumetric_fog_enabled = RenderingServer.get_current_rendering_method()=="forward_plus"
	env.volumetric_fog_density=.012
	env.volumetric_fog_albedo=Color("1d3557")
	env.volumetric_fog_emission_energy=0
	env.volumetric_fog_length=14
	env.fog_enabled = true
	env.fog_light_color = Color("28404c")
	env.fog_density = .0015
	env.fog_sky_affect = .7
	var world := WorldEnvironment.new()
	world.environment = env
	root.add_child(world)
	var moon := SpotLight3D.new()
	moon.name="WindowMoonKey"
	moon.position=Vector3(-1.05,2.65,-4.4)
	moon.light_color = Color("8ecae6")
	moon.light_energy = 5.5
	moon.spot_angle=55;moon.spot_attenuation=1.2;moon.spot_range=11
	moon.shadow_enabled = true;moon.shadow_bias=.03;moon.shadow_normal_bias=.8
	moon.light_size=.16
	moon.light_cull_mask=1
	root.add_child(moon)
	moon.look_at(Vector3(.5,.35,1.7))
	moon.add_to_group("BedroomPrimaryLights")
	var lamp := SpotLight3D.new()
	lamp.name="TungstenDeskPractical"
	lamp.position = Vector3(-.84,1.37,-1.84)
	lamp.rotation_degrees = Vector3(-74,0,0)
	lamp.light_color = Color("ffb703")
	lamp.light_energy = 4.2
	lamp.spot_range = 4
	lamp.spot_angle = 65
	lamp.spot_attenuation = .5
	lamp.light_size = .10
	lamp.shadow_enabled = true
	lamp.shadow_bias=.03
	lamp.light_cull_mask=1
	lamp.shadow_blur = 2
	root.add_child(lamp)
	lamp.add_to_group("BedroomPrimaryLights")
	for setup in [
		[Vector3(.10,1.12,-1.75),Color("4cc9f0"),.6,2.0],
		[Vector3(-1.4,2.15,-2.0),Color("a9c2d5"),2.0,5.0],
		[Vector3(.2,2.35,2.4),Color("e9d0b1"),2.3,5.3],
		[Vector3(-1.6,1.5,1.2),Color("8caec7"),1.20,4.0],
		[Vector3(1.9,1.8,-1.2),Color("c7b497"),1.5,4.5],
		[Vector3(1.2,2.45,-3.1),Color("a9b5bd"),1.35,3.8],
		[Vector3(-.70,1.20,-1.65),Color("ffbb7a"),.85,3.8]]:
		var light := OmniLight3D.new()
		light.position = setup[0]
		light.light_color = setup[1]
		light.light_energy = setup[2]
		light.omni_range = setup[3]
		light.light_cull_mask=1
		light.shadow_enabled=false
		root.add_child(light)
	if RenderingServer.get_current_rendering_method()!="gl_compatibility":
		var probe := ReflectionProbe.new()
		probe.position = Vector3(0,1.6,-.8)
		probe.size = Vector3(6.5,3.0,6.2)
		probe.interior = true
		probe.box_projection = true
		probe.intensity = .55
		probe.cull_mask = 1
		probe.max_distance = 10
		probe.update_mode=ReflectionProbe.UPDATE_ONCE
		root.add_child(probe)
	# Both the room camera and the foreground actor camera must see the light instances.
	for light in root.find_children("*", "Light3D", true, false):
		(light as Light3D).layers = 7
	RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
	for mesh in root.find_children("*","GeometryInstance3D",true,false): mesh.gi_mode=GeometryInstance3D.GI_MODE_STATIC
	return env

static func rain(root: Node3D) -> void:
	var rain := GPUParticles3D.new()
	rain.name = "RainBeyondWindow"
	rain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.amount = 128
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
