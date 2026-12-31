extends SceneTree
var game: Node3D
func _initialize() -> void: call_deferred("run")
func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/"+label+".png")
	print("CAPTURED ",label)
func run() -> void:
	preload("res://tests/test_support.gd").prepare(self)
	root.size=Vector2i(1280,720)
	game=load("res://scenes/main.tscn").instantiate();root.add_child(game)
	game.get_window().focus_exited.disconnect(game.on_focus_lost)
	await create_timer(.7).timeout
	game.menu.route_index=game.menu.route.find("start");game.menu.route_clock=1
	await process_frame;await process_frame
	var motion:=InputEventMouseMotion.new();motion.position=game.menu.position*root.get_visible_rect().size
	Input.parse_input_event(motion);await create_timer(.2).timeout
	await shot("contact-menu-palm-aligned")
	Engine.time_scale=.25
	var press:=InputEventMouseButton.new();press.button_index=MOUSE_BUTTON_LEFT;press.pressed=true;press.position=motion.position
	Input.parse_input_event(press)
	for frame in range(90):
		if game.scene_transition.busy: break
		await process_frame
	if not game.scene_transition.busy:
		print("CONTACT PROBE requested=",press.position," size=",root.get_visible_rect().size," aim=",game.aim," hand=",game.hand_aim," insect=",game.menu.position," landed=",game.menu.landed," selected=",game.menu.selected)
		Engine.time_scale=1;quit(1);return
	while game.scene_transition.elapsed<.35: await process_frame
	await shot("transition-live-reveal")
	Engine.time_scale=1
	while game.scene_transition.busy: await process_frame
	game.condition.heat=.5
	for i in range(12):
		motion=InputEventMouseMotion.new();motion.position=Vector2(580+i*6,440)
		Input.parse_input_event(motion);await process_frame
	await shot("feedback-half-stamina")
	game.condition.heat=.9
	for i in range(10): game.hud.spawn_sweat()
	await create_timer(.06).timeout
	await shot("feedback-limited-sweat")
	Engine.time_scale=.2
	game.brain.change_phase(MosquitoBrain.Phase.ROAM)
	game.brain.dodge(game.brain.position+Vector2(.1,0))
	game.trail_dodge=game.brain.dodges;game.dodge_trail_active=true;game.trail_timer=0
	await create_timer(.12).timeout
	await shot("feedback-blue-dodge")
	Engine.time_scale=1
	game.queue_free();await process_frame;await process_frame;quit()
