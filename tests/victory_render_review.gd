extends SceneTree
var film: CanvasLayer
func _initialize() -> void: call_deferred("run")
func shot(label: String,t: float) -> void:
	film.elapsed=t;film.update_timeline()
	await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://evidence/victory-"+label+".png")
	print("CAPTURED ",label," ",t)
func run() -> void:
	root.size=Vector2i(1280,720)
	film=load("res://scenes/VictoryCinematic.tscn").instantiate()
	film.unlock_path="res://evidence/review-victory-history.cfg"
	film.stats={"clock":"11:42 PM","claps":39}
	root.add_child(film);film.set_process(false)
	await create_timer(.5,true,false,true).timeout
	await shot("fall",1.8);await shot("dive",3.9);await shot("samurai",5.4)
	await shot("wedding",7.0);await shot("family",8.8);await shot("papa",10.0);await shot("tear",12.0);await shot("banner",13.1)
	root.size=Vector2i(960,600);await shot("small-banner",13.1)
	film.queue_free();await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path("res://evidence/review-victory-history.cfg"))
	quit()
