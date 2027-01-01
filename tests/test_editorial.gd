extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	preload("res://tests/test_support.gd").prepare(self)
	var game: Node3D=load("res://scenes/main.tscn").instantiate();root.add_child(game)
	await create_timer(.1).timeout
	var title_visible: bool=game.hud.title_lockup.visible
	game._start_round();await create_timer(.1).timeout;game.pause_game();await create_timer(.3).timeout
	var clean: bool=title_visible and not game.hands.visible and game.hud.panel.get_child_count()==4
	for item in game.hud.panel.get_children(): clean=clean and item.get_theme_stylebox("normal") is StyleBoxEmpty and not item.text.is_empty()
	var first: Button=game.hud.panel.get_child(0);first.grab_focus();await create_timer(.2).timeout
	clean=clean and first.progress>.99
	print("RESULT: ","PASS" if clean else "FAIL"," tracked title, lowered hands, box-free pause and focused 12px text motion")
	game.queue_free();await process_frame;await process_frame;quit(0 if clean else 1)
