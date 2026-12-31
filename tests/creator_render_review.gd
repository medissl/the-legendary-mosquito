extends SceneTree
class ReviewGame:
	extends "res://scripts/main.gd"
	func open_creator_link() -> void: print("CREATOR LINK: ",CREATOR_URL)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	preload("res://tests/test_support.gd").prepare(self)
	root.size=Vector2i(1280,720)
	var game:=ReviewGame.new();root.add_child(game)
	game.get_window().focus_exited.disconnect(game.on_focus_lost)
	await create_timer(.7).timeout
	game.apply_menu_action("creator");game.menu.resume_tour()
	await create_timer(.8).timeout
	game.menu.route_index=game.menu.route.find("github");game.menu.route_clock=1
	await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/creator-medissl.png")
	print("CAPTURED creator-medissl")
	root.size=Vector2i(960,600)
	await create_timer(.2).timeout;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/creator-medissl-small.png")
	print("CAPTURED creator-medissl-small")
	game.queue_free();await process_frame;await process_frame;quit()
