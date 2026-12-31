extends SceneTree
class ReviewGame:
	extends "res://scripts/main.gd"
	func apply_menu_action(action: String) -> void:
		if action!="exit": super.apply_menu_action(action)
var game: Node3D
func _initialize() -> void: call_deferred("run")
func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/"+label+".png")
	print("CAPTURED ",label," transition_time=",game.scene_transition.elapsed)
func land(action: String) -> void:
	game.menu.stage=MenuDirector.Stage.TOUR;game.menu.route_index=game.menu.route.find(action);game.menu.route_clock=1
	await create_timer(.12).timeout
func hit(action: String) -> void:
	await land(action)
	game.aim=game.menu.position;game.hand_aim=game.aim
	game.brain.held=true;game.clap_age=0;game.closing_from=game.clap_animation
	game.menu.request_swat()
	for i in range(40):
		if game.scene_transition.busy: return
		await process_frame
func run() -> void:
	preload("res://tests/test_support.gd").prepare(self)
	root.size=Vector2i(1280,720)
	game=ReviewGame.new();root.add_child(game)
	game.get_window().focus_exited.disconnect(game.on_focus_lost)
	await create_timer(1.2).timeout
	await land("options");await shot("overhaul-desk-target")
	Engine.time_scale=.25
	await hit("options")
	await shot("overhaul-impact")
	while game.scene_transition.elapsed<.28: await process_frame
	await shot("overhaul-shockwave")
	Engine.time_scale=1.0
	await create_timer(.8).timeout
	await land("sound");await shot("overhaul-options-paper")
	await hit("back");await create_timer(.9).timeout
	await hit("options");await create_timer(.9).timeout
	await hit("back");await create_timer(.9).timeout
	await shot("overhaul-stacked-blood")
	await hit("creator");await create_timer(.9).timeout
	await shot("overhaul-creator-paper")
	await hit("back");await create_timer(.9).timeout
	root.size=Vector2i(960,600);await create_timer(.2).timeout
	await shot("overhaul-small-desk")
	await hit("options");await create_timer(.9).timeout
	await shot("overhaul-small-options")
	await hit("back");await create_timer(.9).timeout
	await hit("start");await create_timer(.9).timeout
	await shot("overhaul-clock-9pm")
	game.condition.game_seconds=5*3600;game.condition.heat=.9
	game.hud.spawn_sweat();await create_timer(.08).timeout
	await shot("overhaul-fatigue-hud")
	game.pause_game();await create_timer(.25).timeout
	await shot("overhaul-pause")
	game.open_options("paused");await create_timer(.2).timeout
	await shot("overhaul-pause-options")
	game.close_options();game.resume_game()
	game.condition.game_seconds=6*3600-.1
	await create_timer(1.0).timeout
	await shot("overhaul-time-up")
	game.queue_free();await process_frame;await process_frame;quit()
