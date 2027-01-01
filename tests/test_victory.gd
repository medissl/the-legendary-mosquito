extends SceneTree
var failures: int=0
var checks: int=0
const HISTORY="res://evidence/test-victory-history.cfg"
var film: CanvasLayer
func _initialize() -> void: call_deferred("run")
func check(value: bool,label: String) -> void:
	checks+=1
	if value: print("PASS: ",label)
	else: failures+=1;push_error(label)
func make_film() -> CanvasLayer:
	var n: CanvasLayer=load("res://scenes/VictoryCinematic.tscn").instantiate()
	n.unlock_path=HISTORY;n.stats={"clock":"11:42 PM","claps":39};root.add_child(n);n.set_process(false)
	return n
func seek(t: float) -> void: film.elapsed=t;film.update_timeline()
func key() -> InputEventKey:
	var e:=InputEventKey.new();e.keycode=KEY_SPACE;e.pressed=true;return e
func run() -> void:
	preload("res://tests/test_support.gd").prepare(self)
	root.size=Vector2i(1280,720)
	if FileAccess.file_exists(HISTORY): DirAccess.remove_absolute(ProjectSettings.globalize_path(HISTORY))
	film=make_film()
	check(film.FALL_END==8 and film.MEMORIES_END-film.MEMORIES_START==17 and film.CELEBRATION==30,"Ending reserves eight seconds for falling and seventeen for memories")
	check(absf(film.tracks.lament.stream.get_length()-30)<.1,"The supplied choir edit covers the full thirty-second film")
	check(not film.allow_skip and is_equal_approx(Engine.time_scale,.18),"First win begins in slow motion with skip locked")
	seek(2.2);film._unhandled_input(key())
	check(film.elapsed<3 and not film.celebrating,"First-win Space input cannot skip the film")
	seek(8.0)
	check(film.touched_down and film.stage_index==1 and film.fallen.position.is_equal_approx(film.landing),"Body reaches the floor exactly at the thud/dive boundary")
	seek(9.6)
	check(film.story.current_act==0 and film.dream_image.visible,"Samurai flashback renders inside its own viewport")
	seek(14.0);check(film.story.current_act==1,"Wedding follows the samurai act")
	seek(18.5);check(film.story.current_act==2,"Both parents and cradle form the family act")
	seek(23.0);check(film.story.current_act==3 and film.chime_played,"Baby close-up and Papa chime share their cue")
	seek(28.2);check(film.tear.visible and not film.dream_image.visible,"Reality returns for a single glossy tear")
	seek(30.0)
	check(film.celebrating and film.buttons.visible and is_equal_approx(Engine.time_scale,1.0),"Celebration restores normal time and reveals both result buttons")
	var config:=ConfigFile.new();config.load(HISTORY)
	check(config.get_value("ending","completed",false),"Only reaching the ending persistently unlocks later skips")
	var requests: Array[int]=[0]
	film.replay_requested.connect(func():requests[0]+=1)
	film.buttons.get_child(0).pressed.emit();film.buttons.get_child(0).pressed.emit()
	check(requests[0]==1 and film.exit_requested,"Replay signals once and blocks stacked transitions")
	film.queue_free();await process_frame
	film=make_film();check(film.allow_skip,"A later victory reads the saved cinematic unlock")
	seek(1.9);film._unhandled_input(key());check(not film.celebrating,"Repeat-win skip remains unavailable for the opening two seconds")
	seek(2.1);film._unhandled_input(key());check(film.celebrating and Engine.time_scale==1,"Repeat-win Space skips to a complete result state")
	var menu_calls: Array[int]=[0]
	film.menu_requested.connect(func():menu_calls[0]+=1)
	film.buttons.get_child(1).pressed.emit()
	check(menu_calls[0]==1,"Main Menu emits its dedicated transition request")
	film.queue_free();await process_frame
	film=make_film();film.reduced_motion=true;seek(2.1)
	var mouse:=InputEventMouseButton.new();mouse.button_index=MOUSE_BUTTON_LEFT;mouse.pressed=true
	film._unhandled_input(mouse)
	check(film.celebrating and not film.confetti.emitting,"Repeat-win click skip respects reduced-motion confetti")
	film.queue_free();await process_frame
	check(Engine.time_scale==1,"Destroying the scene always restores global time")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(HISTORY))
	print("RESULT: %d cinematic checks, %d failures"%[checks,failures]);quit(0 if failures==0 else 1)
