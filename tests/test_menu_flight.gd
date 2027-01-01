extends SceneTree
var failures: int=0
var checks: int=0
func _initialize() -> void: call_deferred("run")
func check(value: bool,label: String) -> void:
	checks+=1
	if value: print("PASS: ",label)
	else: failures+=1;push_error(label)
func run() -> void:
	preload("res://tests/test_support.gd").prepare(self)
	var game: Node3D=load("res://scenes/main.tscn").instantiate();root.add_child(game)
	await process_frame;game.set_process(false)
	for page in ["menu","options","creator"]:
		game.mode=page;game.options_return="menu"
		game.nightstand.set_view(game.camera,true,page,1)
		game.desk_page.configure("" if page=="menu" else page,false,game.camera,game.nightstand.position)
		game.nightstand.update_layout(game.camera,root.get_visible_rect().size)
		game.desk_page.update_layout(game.camera,root.get_visible_rect().size)
		game.menu.configure_page(page)
		game.menu.stage=MenuDirector.Stage.TOUR
		game.menu.route_index=game.menu.route.find("start") if page=="menu" else 0
		game.menu.route_clock=.699;game.menu.origin=Vector2(.5,.65)
		game.menu.advance_tour(0,root.get_visible_rect().size);game.animate_insect(.016)
		var before: Vector3=game.insect.global_position
		game.menu.advance_tour(.002,root.get_visible_rect().size);game.animate_insect(.002)
		var jump: float=before.distance_to(game.insect.global_position)
		print(page," landing movement=",jump)
		check(jump<.02,page+": landing does not teleport between hover depth and prop depth")
		game.menu.route_clock=2.649;game.menu.advance_tour(0,root.get_visible_rect().size);game.animate_insect(.016)
		before=game.insect.global_position
		game.menu.advance_tour(.002,root.get_visible_rect().size);game.animate_insect(.002)
		check(before.distance_to(game.insect.global_position)<.02,page+": takeoff starts at the actual landing point")
		check(game.insect.visible,page+": insect stays visible throughout flight")
	game.menu.configure_page("options");game.mode="options"
	game.nightstand.set_view(game.camera,true,"options",1)
	game.desk_page.configure("options",false,game.camera,game.nightstand.position)
	game.desk_page.update_layout(game.camera,root.get_visible_rect().size)
	game.menu.selected="sound";game.menu.hit_position=game.menu.position
	game.menu.stage=MenuDirector.Stage.SWAT;game.menu.clock=0
	var continuous: bool=true
	var visible: bool=true
	var previous: Vector2=game.menu.position
	for i in range(45):
		game.menu.step(.01,Vector2.ZERO,root.get_visible_rect().size);game.animate_insect(.01)
		continuous=continuous and game.menu.position.distance_to(previous)<.02
		visible=visible and game.insect.visible;previous=game.menu.position
	check(continuous and visible,"Option toggles flutter into the next flight without hiding or popping")
	check(game.menu.stage==MenuDirector.Stage.TOUR and game.menu.route_index==1,"Selecting Sound flies onward to Graphics rather than respawning on Sound")
	game.queue_free();await process_frame;await process_frame
	print("RESULT: %d menu flight checks, %d failures"%[checks,failures]);quit(failures)
