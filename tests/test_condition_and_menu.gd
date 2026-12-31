extends SceneTree
const Condition=preload("res://scripts/player_condition.gd")
var failures:int=0
var checks:int=0
func check(value:bool,label:String)->void:
	checks+=1
	if value: print("PASS: ",label)
	else: failures+=1;push_error(label)
func _initialize()->void:
	var c=Condition.new()
	check(c.clock_text()=="9:00 PM","Clock begins at 9 PM")
	c.step(1800,10)
	check(c.clock_text()=="2:00 AM" and not c.deadline_reached(),"Thirty real minutes have not reached the deadline")
	c.step(360,10)
	check(c.clock_text()=="3:00 AM" and c.deadline_reached(),"Deadline is exactly 36 active real minutes")
	c=Condition.new()
	for i in range(5): check(c.try_clap(),"Five catch/finish claps remain possible")
	for i in range(16): c.try_clap()
	check(c.lock_remaining>0 and not c.try_clap(),"Blind rapid clapping briefly exhausts the hands")
	c.step(1,0)
	check(c.try_clap(),"Hands recover after the fatigue lock")
	c=Condition.new()
	var comfortable: bool=true
	for i in range(36):
		comfortable=comfortable and c.try_clap();c.miss();c.step(1.0/3.0,0)
	check(comfortable and c.lock_remaining==0,"Three missed claps per second for twelve seconds do not exhaust the player")
	c=Condition.new();c.heat=.5
	var finishable: bool=true
	for i in range(5): finishable=finishable and c.try_clap();c.step(.1,0)
	check(finishable and c.lock_remaining==0,"Five finishing claps remain possible from half stamina")
	var vp:=Vector2(1280,720)
	var pages:=MenuDirector.new()
	pages.configure_page("options");check(pages.targets.size()==4,"Options exposes four printed mosquito targets")
	pages.configure_page("creator");check(pages.targets==["github","back"],"Creator exposes GitHub and its stamped Back target")
	pages.configure_page("");check(pages.targets.is_empty(),"Gameplay has no desk navigation targets")
	var m:=MenuDirector.new()
	m.clock=60;m.request_swat();m.step(.08,MenuDirector.button_anchor("options",vp),vp)
	check(m.event=="miss" and m.stage==MenuDirector.Stage.TOUR,"Empty targets never activate, even after a long wait")
	m.route_index=MenuDirector.ROUTE.find("options");m.route_clock=1
	m.step(.01,Vector2.ZERO,vp)
	var aim:Vector2=m.position
	m.request_swat();m.step(.08,aim,vp)
	check(m.event=="hit" and m.selected=="options","Only contact with the landed mosquito activates its prop")
	m.reset();m.route_index=MenuDirector.ROUTE.find("options");m.route_clock=1
	m.step(.01,Vector2.ZERO,vp);aim=m.position;m.request_swat();m.step(.08,aim,vp)
	check(m.residue.options.size()==2 and m.residue.options[0].offset!=m.residue.options[1].offset,"Returning preserves blood and another hit adds a different position")
	m.reset();m.route_index=1;m.route_clock=2.63;m.step(.01,Vector2.ZERO,vp)
	m.request_swat();m.step(.08,m.position,vp)
	check(m.event=="miss","A mosquito that leaves before contact cannot activate the prop")
	print("RESULT: %d state/menu checks, %d failures"%[checks,failures])
	quit(0 if failures==0 else 1)
