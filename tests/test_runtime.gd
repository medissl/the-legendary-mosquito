extends SceneTree
## Integration test: drive the public input path and capture the real rendered states.
var game: Node3D
var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS: ", description)
	else:
		failures += 1
		push_error(description)

func frames(count: int) -> void:
	for i in range(count):
		await process_frame

func key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	await frames(1)
	e = InputEventKey.new()
	e.keycode = code
	Input.parse_input_event(e)
	await frames(1)

func move_to(uv: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = uv * root.get_visible_rect().size
	Input.parse_input_event(e)
	await frames(2)

func mouse(pressed: bool, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = pressed
	e.position = game.aim * root.get_visible_rect().size
	Input.parse_input_event(e)
	await frames(2)
	if pressed: await create_timer(.085).timeout

func capture(filename: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/" + filename + ".png")
	print("CAPTURED ", filename)

func wait_for_opening() -> void:
	for i in range(2400):
		if game.brain.phase == MosquitoBrain.Phase.TELEGRAPH:
			await move_to(game.brain.position)
		if game.brain.phase == MosquitoBrain.Phase.OPENING:
			return
		await frames(1)
	check(false, "Opening must arrive in the live game")

func run() -> void:
	preload("res://tests/test_support.gd").prepare(self)
	root.size = Vector2i(1280, 720)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames(60)
	check(game.mode == "menu", "Clean launch reaches the title")
	check(game.camera.current and game.insect.visible, "Current camera and visible 3D mosquito")
	check(game.wings.size() == 2, "Both exported wing hinges are animated")
	await capture("title")
	await key(KEY_ENTER)
	await key(KEY_TAB)
	check(game.mode=="menu" and not game.scene_transition.busy,"Enter and Tab cannot bypass mosquito selection")
	game.menu.route_index=game.menu.route.find("start");game.menu.route_clock=1
	await frames(2)
	await move_to(game.menu.position)
	game.hand_aim=game.aim
	await mouse(true);await mouse(false)
	await create_timer(1.0).timeout
	check(game.mode == "playing", "Slapping the landed mosquito starts the game")
	await move_to(Vector2(.45, .55))
	check(game.aim.distance_to(Vector2(.45, .55)) < .01, "Mouse motion moves the hands without an aiming marker")
	await capture("gameplay")
	var before: int = game.brain.claps
	await mouse(true, MOUSE_BUTTON_RIGHT)
	await mouse(false, MOUSE_BUTTON_RIGHT)
	check(game.brain.claps == before, "Right click never claps")
	await mouse(true)
	await mouse(false)
	check(game.brain.claps == before + 1, "Left click claps through the live input path")
	await key(KEY_ESCAPE)
	check(game.mode == "paused", "Escape pauses")
	var paused_time: float = game.brain.elapsed
	await frames(12)
	check(is_equal_approx(paused_time, game.brain.elapsed), "Pause freezes the mosquito's escape clock")
	await capture("paused")
	await key(KEY_ESCAPE)
	check(game.mode == "playing", "Escape resumes")
	await key(KEY_M)
	check(game.muted, "Sound toggle works")
	await key(KEY_M)
	await wait_for_opening()
	await capture("opening")
	await mouse(true)
	check(game.brain.phase == MosquitoBrain.Phase.CAUGHT, "A timed left-click contact catches the rendered mosquito")
	await capture("caught")
	var contact_pose: float = game.clap_animation
	await create_timer(.6).timeout
	check(game.brain.held and game.hand_contact_stop>=0 and absf(game.clap_animation-contact_pose)<.0001,"Holding keeps the hands stopped at their first collision")
	await mouse(false)
	await create_timer(.43).timeout
	check(game.brain.phase != MosquitoBrain.Phase.CAUGHT, "The live game lets a released mosquito escape")
	await wait_for_opening()
	await mouse(true)
	check(game.brain.phase == MosquitoBrain.Phase.CAUGHT, "A second timing opportunity is catchable")
	for i in range(4):
		await mouse(false)
		await frames(1)
		await mouse(true)
	await frames(4)
	check(game.brain.phase == MosquitoBrain.Phase.DEAD and game.mode == "cinematic", "Five real input claps trigger the dedicated victory film")
	game.victory_cinematic.unlock_path="res://evidence/runtime-victory-history.cfg"
	game.victory_cinematic.elapsed=12.5;game.victory_cinematic.update_timeline()
	await capture("ending")
	game.victory_cinematic.buttons.get_child(0).pressed.emit()
	await create_timer(.85).timeout
	check(game.mode == "playing" and game.brain.claps == 0, "Replay starts a fresh round")
	await key(KEY_ESCAPE)
	await key(KEY_H)
	check(game.hud.help_open, "Optional timing help opens")
	await key(KEY_F8)
	check(game.reduced_motion, "Reduced impact motion toggle works")
	await frames(60)
	print("RENDER: ", RenderingServer.get_video_adapter_name())
	print("FPS_SAMPLE: ", Engine.get_frames_per_second())
	print("RESULT: %d integration checks, %d failures" % [checks, failures])
	game.queue_free()
	game = null
	await frames(4)
	DirAccess.remove_absolute(ProjectSettings.globalize_path("res://evidence/runtime-victory-history.cfg"))
	# Fixed-fps headless simulation can finish before the real audio mixing thread ticks.
	OS.delay_msec(60)
	call_deferred("quit", 0 if failures == 0 else 1)
