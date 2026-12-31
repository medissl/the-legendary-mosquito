extends SceneTree
var checks: int=0
var failures: int=0
func check(value: bool,label: String) -> void:
	checks+=1
	if value: print("PASS: ",label)
	else: failures+=1;push_error(label)
func _initialize() -> void:
	var viewport:=Vector2(1280,720)
	var director:=MenuDirector.new()
	var visited: Array[String]=[]
	for i in range(2400):
		director.step(.01,Vector2.ZERO,viewport)
		if director.landed and (visited.is_empty() or visited.back()!=director.landing_action): visited.append(director.landing_action)
	check(visited.slice(0,4)==["start","options","creator","exit"],"All four main props are visited in order")
	for action in MenuDirector.ACTIONS:
		director=MenuDirector.new();director.route_index=MenuDirector.ROUTE.find(action);director.route_clock=1
		director.step(.01,Vector2.ZERO,viewport)
		var target: Vector2=director.position
		director.request_swat();director.step(.08,target,viewport)
		check(director.event=="hit" and director.selected==action,"Landed mosquito contact selects "+action)
		check(director.residue[action].size()==1,"Selection records a physical splat for "+action)
		director.reset();director.route_index=MenuDirector.ROUTE.find(action);director.route_clock=1
		director.step(.01,Vector2.ZERO,viewport)
		target=director.position;director.request_swat();director.step(.08,target,viewport)
		check(director.residue[action].size()==2,"A return visit retains both splats for "+action)
		check(director.residue[action][0].offset!=director.residue[action][1].offset,"Repeated marks occupy different positions for "+action)
	check(not director.has_method("choose_with_keyboard"),"Keyboard menu-selection bypass has been removed")
	print("RESULT: %d strict menu checks, %d failures"%[checks,failures])
	quit(0 if failures==0 else 1)
