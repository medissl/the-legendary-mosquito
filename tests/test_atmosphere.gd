extends SceneTree
var checks: int=0
var failures: int=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if ok: print("PASS: ",label)
	else: failures+=1;push_error(label)
func run() -> void:
	preload("res://tests/test_support.gd").prepare(self)
	var game: Node3D=load("res://scenes/main.tscn").instantiate();root.add_child(game)
	await process_frame;await process_frame
	var env: Environment=game.room_environment
	check(env!=null and game.actor_camera.current,"Environment and foreground camera initialize completely")
	check(env.tonemap_mode==Environment.TONE_MAPPER_ACES and is_equal_approx(env.tonemap_exposure,1.05) and is_equal_approx(env.tonemap_white,6),"ACES/exposure/white pipeline matches the brief")
	check(env.ambient_light_color==Color("1e3250") and is_equal_approx(env.ambient_light_energy,.55),"Updated moonlight ambient keeps the bedroom readable")
	check(is_equal_approx(env.ssao_radius,.8) and is_equal_approx(env.ssao_intensity,2.2) and is_equal_approx(env.ssao_detail,.5),"SSAO parameters match the supporting render profile")
	check(is_equal_approx(env.volumetric_fog_density,.012) and env.volumetric_fog_albedo==Color("1d3557"),"Volumetric atmosphere parameters match the brief")
	check(not env.glow_enabled and is_equal_approx(env.glow_intensity,.6) and is_equal_approx(env.glow_bloom,.15),"Startup defaults disable expensive bloom while preserving the optional profile")
	var shadow_count: int=0
	for light in game.nightstand.find_children("*","Light3D",true,false):
		if light.shadow_enabled: shadow_count+=1
	check(shadow_count==2,"Menu has only two shadow-casting primary spots")
	check(game.find_children("*","DirectionalLight3D",true,false).is_empty(),"No generic directional room light remains")
	var room_root: Node3D=game.get_child(0)
	var room: MeshInstance3D=room_root if room_root is MeshInstance3D else room_root.find_children("*","MeshInstance3D",true,false)[0]
	var textured: bool=false
	for i in range(room.mesh.get_surface_count()):
		var material: Material=room.get_surface_override_material(i)
		if material is StandardMaterial3D and material.normal_texture is NoiseTexture2D: textured=true
	check(textured,"Procedural PBR reaches the single batched root room mesh, not only child meshes")
	for emitter in game.find_children("*","GPUParticles3D",true,false): check(emitter.amount<150,"Particle emitter respects the budget")
	game.queue_free();await process_frame;await process_frame
	print("RESULT: %d atmosphere checks, %d failures"%[checks,failures]);quit(failures)
