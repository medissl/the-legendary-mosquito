extends SceneTree
var game: Node3D
var failures: int=0
func _initialize() -> void: call_deferred("run")
func frames(n: int) -> void:
	for i in range(n): await process_frame
func move_to(uv: Vector2) -> void:
	var event:=InputEventMouseMotion.new();event.position=uv*root.get_visible_rect().size
	Input.parse_input_event(event);await frames(12)
func run() -> void:
	preload("res://tests/test_support.gd").prepare(self)
	root.size=Vector2i(1280,720)
	game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
	game.get_window().focus_exited.disconnect(game.on_focus_lost)
	await frames(12)
	game.menu.route_index=game.menu.route.find("options");game.menu.route_clock=.8
	await frames(2)
	var size: Vector2=root.get_visible_rect().size
	await move_to(game.menu.position)
	var palm: Vector2=game.camera.unproject_position(game.hands.to_global(Vector3(0,.030,0)*game.HAND_MODEL_SCALE))/size
	var offset: Vector2=palm-game.hand_aim
	print("VISIBLE PALM OFFSET PX: ",offset*size)
	# Aim by the rendered palm, as a player without a crosshair must do.
	await move_to(game.menu.position-offset)
	palm=game.camera.unproject_position(game.hands.to_global(Vector3(0,.030,0)*game.HAND_MODEL_SCALE))/size
	print("PALM TO INSECT PX: ",(palm-game.menu.position)*size)
	var press:=InputEventMouseButton.new();press.button_index=MOUSE_BUTTON_LEFT;press.pressed=true;press.position=game.aim*size
	Input.parse_input_event(press)
	await frames(7)
	if not game.scene_transition.busy:
		failures+=1;push_error("A clap aimed with the visible palm must select the landed mosquito")
	else: print("PASS: A clap aimed with the visible palm selects the landed mosquito")
	game.queue_free();await frames(3)
	print("RESULT: ",failures," visible-palm failures");quit(failures)
