extends SceneTree
var checks: int=0
var failures: int=0
var game: Node3D
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if ok: print("PASS: ",label)
	else: failures+=1;push_error(label)
func capture(label: String) -> void:
	if DisplayServer.get_name()=="headless": return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/boss-"+label+".png")
func mouse(pressed_value: bool) -> void:
	var event:=InputEventMouseButton.new();event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=pressed_value;event.position=game.brain.position*root.get_visible_rect().size
	game._unhandled_input(event)
func run() -> void:
	preload("res://tests/test_support.gd").prepare(self)
	root.size=Vector2i(1280,720)
	game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
	game.get_window().focus_exited.disconnect(game.on_focus_lost)
	game._start_round();game.brain.rng.seed=42
	await process_frame;await process_frame
	check(game.samurai.pieces.size()==3 and game.samurai.visible,"All three removable samurai assemblies appear in gameplay")
	check(game.clap_volume is Area3D and game.clap_volume.collision_mask==1<<16,"Palm contact has an isolated physical Area3D layer")
	for expected_hp in [3,2,1,0]:
		for frame in range(1200):
			if game.brain.phase==MosquitoBrain.Phase.PERCHED:
				var creep:=InputEventMouseMotion.new();creep.position=game.brain.position*root.get_visible_rect().size;game._unhandled_input(creep)
				if game.brain.phase_time>1.2 and game.brain.sneaking(): break
			await process_frame
		var motion:=InputEventMouseMotion.new();motion.position=game.brain.position*root.get_visible_rect().size;Input.parse_input_event(motion)
		await process_frame
		game.set_process(false);game.aim=game.brain.position;game.hand_aim=game.aim;game.animate_hands(0)
		await capture("phase-%d"%(5-expected_hp))
		game.set_process(true)
		mouse(true)
		for frame in range(30):
			await process_frame
			if paused or game.brain.hp==expected_hp: break
		check(game.brain.hp==expected_hp,"A visible-palm clap deals exactly one hit: HP %d"%expected_hp)
		check(paused,"Every successful hit freezes gameplay")
		await capture("impact-%d"%(4-expected_hp))
		if paused: await game.scene_transition.hit_stop_finished
		mouse(false)
		if expected_hp>0:
			check(game.samurai.debris.size()==4-expected_hp,"Exactly one corresponding gear body detaches")
			for frame in range(30): await process_frame
			check(game.brain.phase!=MosquitoBrain.Phase.CAUGHT,"Armor fake-out automatically resumes flight")
		else:
			check(game.mode=="cinematic" and is_instance_valid(game.victory_cinematic),"Fourth hit starts the existing victory film once")
			if is_instance_valid(game.victory_cinematic): game.victory_cinematic.unlock_path="res://evidence/samurai-test-unlock.cfg"
	check(game.combat_fx.echoes.size()==3 and game.combat_fx.rings.size()==4,"Combat uses fixed bounded effect pools")
	game.clear_victory();game._start_round();await process_frame
	check(game.samurai.debris.is_empty() and game.brain.hp==4,"Replay restores all gear and removes old rigid bodies")
	for piece in game.samurai.pieces: check(piece.get_parent()==game.samurai and piece.transform==Transform3D.IDENTITY,"Reset reattaches gear at its original local transform")
	# Validate real physics overlap separately from the latency-free contact sweep.
	game.set_process(false)
	game.clap_volume.update_volume(Vector2(.5,.5),Vector2(.5,.5),2.1,true)
	await physics_frame;await physics_frame;await physics_frame
	check(game.clap_volume.get_overlapping_areas().has(game.clap_volume.hurt_area),"The expanded physical volume overlaps an aligned mosquito hurt area")
	game.clap_volume.update_volume(Vector2(.2,.2),Vector2(.8,.7),2.1,true)
	await physics_frame;await physics_frame;await physics_frame
	check(not game.clap_volume.get_overlapping_areas().has(game.clap_volume.hurt_area),"The physical volume excludes a distant mosquito")
	game.queue_free();await process_frame;await process_frame
	print("RESULT: %d samurai integration checks, %d failures"%[checks,failures]);quit(failures)
