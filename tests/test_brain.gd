extends SceneTree
var failures: int = 0
var checks: int = 0
func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(description)
	else: print("PASS: ", description)
func opening(b: MosquitoBrain) -> void:
	for i in range(2400):
		b.step(.01, Vector2.ZERO, 0)
		if b.phase == MosquitoBrain.Phase.OPENING: return
	check(false,"A genuine timing opportunity must arrive")
func clap(b: MosquitoBrain, aim: Vector2) -> String:
	b.press(aim,0)
	b.step(.07,aim,0)
	return b.event
func _initialize() -> void:
	var b := MosquitoBrain.new(42)
	b.step(.016,b.position,3)
	check(b.phase == MosquitoBrain.Phase.DODGE,"Fast approaches trigger instinct")
	b = MosquitoBrain.new(42)
	b.change_phase(MosquitoBrain.Phase.TAUNT)
	check(clap(b,b.position)=="miss","Slow approaches alone cannot catch it")
	b = MosquitoBrain.new(42)
	opening(b)
	check(clap(b,b.position+Vector2(.08,0))=="miss","A clap outside the actual palm area misses")
	b = MosquitoBrain.new(42)
	opening(b)
	check(clap(b,b.position)=="caught","Aligned contact during the lapse catches it")
	check(b.crushes==1 and b.phase==MosquitoBrain.Phase.CAUGHT,"One catch is not a kill")
	b.step(5,b.position,0)
	check(b.phase==MosquitoBrain.Phase.CAUGHT and b.held,"Holding keeps the palms shut and the mosquito trapped")
	var count: int = b.claps
	b.press(b.position,0)
	check(b.claps==count and b.crushes==1,"Holding cannot synthesize repeated claps")
	b.release()
	b.step(.3,b.position,0)
	check(b.phase==MosquitoBrain.Phase.DODGE,"Releasing without a followup allows escape")
	b = MosquitoBrain.new(42)
	opening(b)
	clap(b,b.position)
	for i in range(4):
		b.release()
		b.step(.09,b.position,0)
		clap(b,b.position)
	check(b.phase==MosquitoBrain.Phase.DEAD,"Five distinct contact claps finish a real catch")
	b.step(10,Vector2.ZERO,10)
	check(b.phase==MosquitoBrain.Phase.DEAD,"Victory is permanent")
	b = MosquitoBrain.new(42)
	for i in range(300):
		b.release()
		clap(b,b.position)
		b.step(.03,b.position,0)
	check(b.phase!=MosquitoBrain.Phase.CAUGHT and b.phase!=MosquitoBrain.Phase.DEAD,"Blind spam cannot win")
	b = MosquitoBrain.new(42)
	opening(b)
	b.press(b.position,0)
	check(b.phase==MosquitoBrain.Phase.OPENING,"Mouse down starts motion, not an instant hit")
	b.step(.07,b.position+Vector2(.1,0),0)
	check(b.phase==MosquitoBrain.Phase.DODGE,"Alignment is checked at contact, not mouse down")
	b = MosquitoBrain.new(42)
	opening(b)
	b.phase_time = MosquitoBrain.OPENING_TIME-.01
	check(clap(b,b.position)=="miss","A contact after the lapse is too late")
	b = MosquitoBrain.new(42)
	b.change_phase(MosquitoBrain.Phase.TELEGRAPH)
	b.feint = false
	b.stretch_duration = .5
	b.phase_time = .46
	b.hover_anchor = b.position
	check(clap(b,b.position)=="caught","Anticipating contact across a state boundary works")
	var durations: Array[float] = []
	for seed_value in range(1,21):
		b = MosquitoBrain.new(seed_value)
		durations.append(b.roam_duration)
		opening(b)
	check(durations.min()!=durations.max(),"Rests are not a fixed metronome")
	print("RESULT: %d checks, %d failures" % [checks,failures])
	quit(0 if failures==0 else 1)
