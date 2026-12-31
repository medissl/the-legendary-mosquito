extends SceneTree
func _initialize() -> void: call_deferred("run")
func mouse(pressed: bool,p: Vector2) -> void:
	var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=pressed;e.position=p
	Input.parse_input_event(e)
func run() -> void:
	preload("res://tests/test_support.gd").prepare(self)
	root.size=Vector2i(1280,720)
	var game: Node3D=load("res://scenes/main.tscn").instantiate();root.add_child(game)
	game.get_window().focus_exited.disconnect(game.on_focus_lost)
	game._start_round();game.brain=MosquitoBrain.new(42)
	await create_timer(0).timeout
	var pointer:=Vector2(.5,.8);var reaction: float=0;var followup: float=0
	var caught: bool=false;var frames: int=0;var max_error: float=0
	for frame in range(4200):
		frames=frame
		var size: Vector2=root.get_visible_rect().size
		var next: Vector2=pointer.move_toward(game.brain.position,.23/60.0)
		var e:=InputEventMouseMotion.new();e.position=next*size;e.relative=(next-pointer)*size
		Input.parse_input_event(e);pointer=next
		if game.brain.phase==MosquitoBrain.Phase.OPENING:
			reaction+=1.0/60
			if reaction>.1 and not game.brain.held and game.brain.in_palms(pointer): mouse(true,pointer*size)
		else: reaction=0
		if game.brain.phase==MosquitoBrain.Phase.CAUGHT:
			caught=true;followup+=1.0/60
			if followup>.12 and game.brain.held: mouse(false,pointer*size)
			if followup>.19: mouse(true,pointer*size);followup=0
		elif game.brain.held and game.brain.pending_contact<0: mouse(false,pointer*size)
		await create_timer(0).timeout
		if game.mode=="cinematic": break
		var palm: Vector2=game.camera.unproject_position(game.hands.to_global(Vector3(0,.030,0)*game.HAND_MODEL_SCALE))
		max_error=maxf(max_error,palm.distance_to(game.hand_aim*size))
	var won: bool=game.mode=="cinematic" and game.brain.phase==MosquitoBrain.Phase.DEAD
	if won: game.victory_cinematic.unlock_path="res://evidence/live-palm-win-history.cfg"
	print("LIVE INPUT: ",frames/60.0," simulated seconds, ",game.brain.claps," claps, max palm alignment error ",max_error,"px")
	print("RESULT: ","PASS" if won and caught and max_error<1 else "FAIL"," a slow mouse approach, 100ms reaction and visible-palm aiming can win without setting aim/hand positions")
	game.queue_free();await process_frame;await process_frame
	quit(0 if won and caught and max_error<1 else 1)
