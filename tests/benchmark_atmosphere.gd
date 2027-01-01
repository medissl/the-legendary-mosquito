extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	preload("res://tests/test_support.gd").prepare(self)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.size=Vector2i(1280,720)
	var game: Node3D=load("res://scenes/main.tscn").instantiate();root.add_child(game)
	game.get_window().focus_exited.disconnect(game.on_focus_lost)
	game._start_round()
	# Warm textures, shadow maps, particle pipelines and one-time reflection capture.
	await create_timer(4).timeout
	var times: Array[float]=[]
	var start: int=Time.get_ticks_usec()
	for i in range(240):
		var tick: int=Time.get_ticks_usec();await process_frame
		times.append(float(Time.get_ticks_usec()-tick)/1000.0)
	var fps: float=240000000.0/float(Time.get_ticks_usec()-start)
	times.sort()
	print("BENCHMARK backend=%s quality=%d adapter=%s mean_fps=%.1f median_ms=%.2f p95_ms=%.2f draw_calls=%d primitives=%d"%[RenderingServer.get_current_rendering_method(),game.quality_level,RenderingServer.get_video_adapter_name(),fps,times[120],times[228],Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/benchmark-%s-%d.png"%[RenderingServer.get_current_rendering_method(),game.quality_level])
	game.queue_free();await process_frame;await process_frame;quit()
