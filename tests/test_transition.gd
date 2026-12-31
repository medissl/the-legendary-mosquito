extends SceneTree
var checks: int=0
var failures: int=0
func _initialize() -> void: call_deferred("run")
func check(value: bool,label: String) -> void:
	checks+=1
	if value: print("PASS: ",label)
	else: failures+=1;push_error(label)
func frames(n: int) -> void:
	for i in range(n): await process_frame
func run() -> void:
	preload("res://tests/test_support.gd").prepare(self)
	root.size=Vector2i(1280,720)
	var transition: Node=root.get_node("SceneTransition")
	var calls: Array[int]=[0]
	var action: Callable=func():calls[0]+=1
	check(transition.change_action(action,Vector2(320,180)),"A transition accepts its first request")
	check(transition.layer==100 and transition.origin.is_equal_approx(Vector2(.25,.25)),"Layer 100 effect uses the exact clap coordinates")
	check(paused and not transition.change_action(action),"Hit-stop pauses animations and rejects stacked transitions")
	await frames(3)
	check(paused and calls[0]==0,"Hit-stop holds the original scene during its opening frames")
	await frames(6)
	check(not paused and calls[0]==0,"Animations resume after the 0.12 second hit-stop")
	await create_timer(.06).timeout
	check(calls[0]==1,"The incoming scene is ready as the expanding circle starts")
	await create_timer(.20).timeout
	check(calls[0]==1,"The incoming scene swaps only once while the circle reveals it")
	await create_timer(.45).timeout
	check(not transition.busy and transition.overlay.mouse_filter==Control.MOUSE_FILTER_IGNORE,"The 0.75-second transition releases all mouse input")
	check(not transition.overlay.visible and not transition.word.visible,"No rectangle or onomatopoeia remains over the new scene")
	check(transition.change_scene("res://tests/fixtures/transition_target.tscn"),"The public change_scene(path) API accepts a packed scene")
	await create_timer(.85).timeout
	check(current_scene!=null and current_scene.name=="TransitionTarget","The public API actually swaps the SceneTree scene")
	check(root.get_node("SceneTransition")==transition,"The singleton survives an actual scene-file change")
	transition.reduced_motion=true
	check(transition.change_action(action) and not paused,"Reduced motion uses the same service without a hit-stop")
	await create_timer(.85).timeout
	check(calls[0]==2 and not transition.busy,"Reduced motion still swaps once and finishes cleanly")
	print("RESULT: %d universal transition checks, %d failures"%[checks,failures])
	quit(0 if failures==0 else 1)
