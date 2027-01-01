extends SceneTree
var failures: int=0
var checks: int=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if ok: print("PASS: ",label)
	else: failures+=1;push_error(label)
func opening(b: MosquitoBrain) -> void:
	for i in range(3600):
		b.step(.01,b.position,0)
		if b.phase==MosquitoBrain.Phase.OPENING: return
	check(false,"A vulnerable hover must arrive")
func hit(b: MosquitoBrain) -> void:
	b.press(b.position,0);b.step(.08,b.position,0)
func _initialize() -> void:
	var b:=MosquitoBrain.new(42)
	check(b.hp==4 and b.roam_duration>=5.5 and b.roam_duration<=9.0,"Four HP and longer searching cycles between brief openings")
	b.step(.02,b.position,5)
	check(b.phase==MosquitoBrain.Phase.DODGE and b.event=="alert","Fast nearby hand movement triggers wind-sense escape and an alert")
	opening(b);b.press(b.position,0);b.step(.04,b.position,0)
	check(b.hp==4,"Clap has a real animation wind-up")
	b.step(.03,b.position,0)
	check(b.hp==3 and b.event=="armor" and b.broken_piece==0,"First contact knocks off only the hat")
	var count: int=b.claps;b.press(b.position,0)
	check(b.claps==count,"Holding never generates more claps")
	b.step(.26,b.position,0)
	check(b.phase==MosquitoBrain.Phase.DODGE,"Armor fake-out escapes after 250 ms even while held")
	b.release();opening(b)
	check(is_equal_approx(b.hover_time(),.40),"Phase two open-air hover lasts 400 ms")
	hit(b);check(b.hp==2 and b.broken_piece==1,"Second hit detaches armor and katana")
	b.release();opening(b);check(is_equal_approx(b.hover_time(),.35),"Berserk open-air hover lasts 350 ms")
	hit(b);check(b.hp==1 and b.broken_piece==2,"Third hit knocks off the pants")
	b.release();opening(b);hit(b)
	check(b.hp==0 and b.phase==MosquitoBrain.Phase.DEAD and b.event=="dead","Only the fourth distinct timed hit is fatal")
	b.step(10,Vector2.ZERO,5);check(b.hp==0,"A fatal hit cannot be undone")
	b=MosquitoBrain.new(42);opening(b)
	b.press(b.position+Vector2(.13,0),0);b.step(.09,b.position+Vector2(.13,0),0)
	check(b.hp==4 and b.active_remaining>0,"The 120 ms active window survives the first missed contact sample")
	b.step(.03,b.position,0);check(b.hp==3,"Moving through the palm during that window registers a hit")
	b=MosquitoBrain.new(42);opening(b)
	b.press(b.position+Vector2(.2,0),0);b.step(.22,b.position+Vector2(.2,0),0)
	check(b.hp==4 and b.misses==1 and b.event=="miss","Outside contacts miss once, after the active window ends")
	b=MosquitoBrain.new(42);opening(b)
	check(b.in_palms(b.position+Vector2(.032,0)) and not b.in_palms(b.position+Vector2(.036,0)),"Hit zone matches the visible palms without the 35 percent expansion")
	var dodged: int=0
	for seed_value in range(1,201):
		b=MosquitoBrain.new(seed_value);b.hp=3;b.press(b.position,0)
		if b.event=="parry": dodged+=1
	check(dodged>75 and dodged<125,"Early sloppy phase-two claps receive approximately fifty percent parries")
	b=MosquitoBrain.new(42);b.press(Vector2.ZERO,0);b.step(.22,Vector2.ZERO,0)
	check(b.phase==MosquitoBrain.Phase.PANIC and b.misses==1,"A clap outside the palms triggers panic flight")
	b.step(3.3,Vector2.ZERO,0);check(b.phase==MosquitoBrain.Phase.PANIC,"Panic cannot be baited into a free hover")
	b.step(.25,Vector2.ZERO,0);check(b.phase!=MosquitoBrain.Phase.PANIC,"Panic calms after 3.5 seconds")
	b=MosquitoBrain.new(42);b.change_phase(MosquitoBrain.Phase.PERCHED);b.step(.5,b.perch_targets[b.perch_index],0)
	check(b.perch_duration>=3 and b.perch_duration<=5 and b.position.is_equal_approx(b.perch_targets[b.perch_index]),"A perch settles onto a room surface for three to five seconds")
	b.hp=3;b.step(.7,b.position,0);hit(b)
	check(b.hp==2,"A steady stealth approach defeats the phase-two parry")
	var parries: int=0
	var parry_stuns: bool=true
	for seed_value in range(1,201):
		b=MosquitoBrain.new(seed_value);b.hp=3;b.change_phase(MosquitoBrain.Phase.OPENING);b.hover_anchor=b.position
		hit(b)
		if b.event=="parry":
			parries+=1;parry_stuns=parry_stuns and b.hp==3 and b.stun_remaining>0 and b.stun_remaining<=.6
	check(parries>75 and parries<125,"Sloppy phase-two approaches receive approximately fifty percent parries")
	check(parry_stuns,"Parries preserve armor and stun the hands for 0.6 seconds")
	print("RESULT: %d boss checks, %d failures"%[checks,failures]);quit(failures)
