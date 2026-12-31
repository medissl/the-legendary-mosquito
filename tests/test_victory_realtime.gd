extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var film: CanvasLayer=load("res://scenes/VictoryCinematic.tscn").instantiate()
	film.unlock_path="res://evidence/realtime-victory-history.cfg";root.add_child(film)
	var start: int=Time.get_ticks_msec()
	while Time.get_ticks_msec()-start<2100: await process_frame
	var running: bool=film.elapsed>1.8 and film.elapsed<2.5 and not film.allow_skip
	while Time.get_ticks_msec()-start<12900: await process_frame
	var done: bool=film.celebrating and Engine.time_scale==1.0
	print("REALTIME: ",(Time.get_ticks_msec()-start)/1000.0," s, timeline ",film.elapsed)
	print("RESULT: ","PASS" if running and done else "FAIL"," real-time timeline survives world slow motion and completes the first-win film")
	film.queue_free();await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("res://evidence/realtime-victory-history.cfg"))
	quit(0 if running and done else 1)
