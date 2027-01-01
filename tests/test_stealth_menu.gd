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
	game.get_window().focus_exited.disconnect(game.on_focus_lost)
	await create_timer(.5).timeout
	check(not game.nightstand.has_node("MenuBedroom") and absf(game.camera.fov-41)<.1,"The original elevated desk composition is restored")
	check(game.nightstand.props.start.has_node("STARTReadableLabel") and game.nightstand.props.options.has_node("OPTIONSReadableLabel"),"Both physical menu labels are explicit and readable")
	var fov: float=game.camera.fov
	game.recoil=.4;game.fov_punch=3.5;await create_timer(.15).timeout
	check(game.camera.h_offset==0 and game.camera.v_offset==0 and absf(game.camera.fov-fov)<.02,"Combat recoil and FOV punch cannot shake or zoom the title camera")
	game.request_scene("creator")
	check(not paused and not game.scene_transition.impact_freeze,"A title selection never enters combat hit-stop")
	await create_timer(.85).timeout
	game._start_round();await create_timer(.1).timeout
	check(is_equal_approx(game.insect.scale.x,.4875),"Gameplay mosquito is 35 percent smaller than the previous model scale")
	check(game.brain.perch_targets.size()==6,"Six actual room surfaces provide perch targets")
	game.brain.change_phase(MosquitoBrain.Phase.PERCHED)
	game.aim=game.brain.perch_targets[game.brain.perch_index];game.hand_aim=game.aim
	await create_timer(1.3).timeout
	check(game.insect.global_position.distance_to(game.PERCH_WORLD[game.brain.perch_index])<.055,"A perched mosquito reaches its physical room surface")
	game.brain.stun_remaining=.6;game.clap_animation=1;game.animate_hands(.01)
	var before: int=game.brain.claps;game.clap()
	check(game.brain.claps==before and game.clap_animation==0 and game.right_pivot.position.x>.215,"Parry knocks the hands open and blocks claps during recovery")
	game.queue_free();await process_frame;await process_frame
	print("RESULT: %d stealth/menu checks, %d failures"%[checks,failures]);quit(failures)
