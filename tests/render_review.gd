extends SceneTree
var game: Node3D
func _initialize() -> void:
	call_deferred("review")
func save_frame(name_value: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/"+name_value+".png")
func review() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	preload("res://tests/test_support.gd").prepare(self)
	root.size=Vector2i(1280,720)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.get_window().focus_exited.disconnect(game.on_focus_lost)
	await create_timer(2).timeout
	await save_frame("title")
	game.start_game()
	game.aim = Vector2(.58,.58)
	game.brain.rng.seed = 42
	await create_timer(1.0).timeout
	await save_frame("gameplay")
	var begin: int = Time.get_ticks_msec()
	var frame_times: Array[float] = []
	for i in range(180):
		var tick: int = Time.get_ticks_usec()
		await process_frame
		frame_times.append(float(Time.get_ticks_usec()-tick)/1000)
	var fps: float = 180000.0/float(Time.get_ticks_msec()-begin)
	frame_times.sort()
	print("BENCHMARK mean_fps=%.1f median_ms=%.2f p95_ms=%.2f draw_calls=%d primitives=%d" % [fps,frame_times[90],frame_times[171],int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))])
	game.pause_game()
	await create_timer(.35).timeout
	await save_frame("paused")
	root.size = Vector2i(960,600)
	await create_timer(.2).timeout
	await save_frame("small-window")
	game.queue_free()
	await process_frame
	await process_frame
	quit()
