extends SceneTree
class SafeGame:
	extends "res://scripts/main.gd"
	var exit_requested: bool=false
	var creator_link_opens: int=0
	func open_creator_link() -> void: creator_link_opens+=1
	func apply_menu_action(action: String) -> void:
		if action=="exit": exit_requested=true
		else: super.apply_menu_action(action)
var game: Node3D
var checks: int=0
var failures: int=0
func _initialize() -> void: call_deferred("run")
func check(value: bool,label: String) -> void:
	checks+=1
	if value: print("PASS: ",label)
	else: failures+=1;push_error(label)
func frames(n: int) -> void:
	for i in range(n): await process_frame
func click(uv: Vector2) -> void:
	var move:=InputEventMouseMotion.new();move.position=uv*root.get_visible_rect().size
	Input.parse_input_event(move)
	var press:=InputEventMouseButton.new();press.button_index=MOUSE_BUTTON_LEFT;press.pressed=true;press.position=move.position
	Input.parse_input_event(press);await create_timer(.10).timeout
	var release:=InputEventMouseButton.new();release.button_index=MOUSE_BUTTON_LEFT;release.position=move.position
	Input.parse_input_event(release)
func land(action: String) -> void:
	game.menu.stage=MenuDirector.Stage.TOUR
	game.menu.route_index=game.menu.route.find(action);game.menu.route_clock=1
	await frames(3)
func hit(action: String) -> void:
	await land(action)
	await click(game.menu.position)
func settled() -> void: await create_timer(.95).timeout
func run() -> void:
	preload("res://tests/test_support.gd").prepare(self)
	root.size=Vector2i(1280,720)
	game=SafeGame.new();root.add_child(game)
	game.get_window().focus_exited.disconnect(game.on_focus_lost)
	await frames(12)
	check(game.time_scale==10.0 and game.condition.clock_text()=="9:00 PM","Default clock has a 36-minute real-time window")
	check(game.hud.find_children("*","Button",true,false).size()==2,"Main desk has no hidden focusable navigation buttons")
	await land("creator");game.menu.clock=70
	await click(MenuDirector.button_anchor("options",root.get_visible_rect().size))
	check(game.mode=="menu" and game.menu.event!="hit" and not game.scene_transition.busy,"An empty option cannot open after any wait")
	await hit("options");await settled()
	check(game.mode=="options" and game.desk_page.visible and game.nightstand.focus_page=="options","Options focuses the actual clipboard")
	if game.mode!="options": game.queue_free();await frames(2);quit(1);return
	check(not game.hud.panel.visible,"Options has no black sidebar or floating control panel")
	var value: bool=game.muted
	await hit("sound");await create_timer(.5).timeout
	check(game.muted!=value and game.mode=="options","Slapping the row mosquito toggles printed Sound without a scene change")
	await hit("sound");await create_timer(.5).timeout
	var quality: int=game.quality_level
	await hit("graphics");await create_timer(.5).timeout
	check(game.quality_level==(quality+1)%3,"Printed Graphics cycles through three quality levels")
	await hit("back");await settled()
	check(game.mode=="menu" and game.nightstand.marks.options.size()==1,"Returning to the desk retains the first blood mark")
	await hit("options");await settled();await hit("back");await settled()
	var marks: Array=game.nightstand.marks.options
	check(marks.size()==2 and marks[0].position.distance_to(marks[1].position)>.015,"A repeated visit adds a distinct visible splat")
	await hit("creator");await settled()
	check(game.mode=="creator" and game.desk_page.page_mode=="creator","Creator is printed on the notebook")
	check(game.CREATOR_URL=="https://github.com/medissl" and game.menu.targets==["github","back"],"Creator only offers the author's GitHub and Back")
	await hit("github");await create_timer(.5).timeout
	check(game.creator_link_opens==1 and game.mode=="creator" and not game.scene_transition.busy,"Swatting the GitHub mosquito opens the link once and keeps the Creator page")
	check(not game.brain.held,"Opening an external browser releases the clap even if the window loses focus")
	await land("back")
	await click(MenuDirector.button_anchor("github",root.get_visible_rect().size))
	check(game.creator_link_opens==1 and game.mode=="creator","An empty GitHub link cannot be activated while the mosquito is on Back")
	await hit("back");await settled()
	await hit("start");await settled()
	check(game.mode=="playing" and not game.nightstand.view_active,"Start restores the gameplay camera through the universal transition")
	game.pause_game();await create_timer(.25).timeout
	var before: float=game.condition.game_seconds
	check(not game.hands.visible and not game.insect.visible,"Pause hides foreground actors above its text")
	await create_timer(.3).timeout
	check(game.condition.game_seconds==before,"Pause freezes the deadline clock")
	game.open_options("paused");await frames(3)
	check(game.desk_page.overlay_mode and not game.scene_transition.busy and not game.nightstand.view_active,"Pause Options remains a clipboard over the existing room")
	game.close_options();game.show_title();await settled()
	check(game.mode=="menu" and not game.scene_transition.busy and game.scene_transition.overlay.mouse_filter==Control.MOUSE_FILTER_IGNORE,"Pause-to-title transition completes and releases mouse input")
	await hit("start");await settled()
	game.condition.game_seconds=6*3600-.1
	await settled()
	check(game.mode=="exhausted" and game.condition.clock_text()=="3:00 AM","The 3 AM deadline reaches the exhausted state")
	game.start_game();await settled()
	check(game.mode=="playing" and game.condition.clock_text()=="9:00 PM","Retry uses the same transition and resets the night")
	game.show_title();await settled();await hit("exit");await settled()
	check(game.exit_requested,"Exit reaches its quit action through the same transition")
	print("RESULT: %d overhaul integration checks, %d failures"%[checks,failures])
	game.queue_free();await frames(2);quit(0 if failures==0 else 1)
