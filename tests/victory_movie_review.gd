extends SceneTree
## Frame-stepped engine capture; production uses a real-time clock independent of slow motion.
var film: CanvasLayer
func _initialize() -> void: call_deferred("run")
func run() -> void:
	root.size=Vector2i(1280,720)
	film=load("res://scenes/VictoryCinematic.tscn").instantiate()
	film.unlock_path="res://evidence/movie-victory-history.cfg"
	film.stats={"clock":"11:42 PM","claps":39};root.add_child(film);film.set_process(false)
	for frame in range(1080):
		film.elapsed=frame/30.0;film.update_timeline()
		await process_frame
	film.queue_free();await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("res://evidence/movie-victory-history.cfg"))
	quit()
