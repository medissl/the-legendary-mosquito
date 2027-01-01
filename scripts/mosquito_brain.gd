class_name MosquitoBrain
extends RefCounted
## A readable four-hit boss. Contact is sampled throughout the visible clap peak.
enum Phase { ROAM, TAUNT, TELEGRAPH, OPENING, DODGE, CAUGHT, DEAD, PERCHED, PANIC }
const PALM_RADII:=Vector2(.034,.049)
const CATCH_RADIUS: float=.035
const STEALTH_SPEED_THRESHOLD: float=.65
const PANIC_TIME: float=3.5
const CONTACT_DELAY: float=.065
const ACTIVE_TIME: float=.12
const OPENING_TIME: float=.45
const FINISH_CLAPS: int=4
var phase: Phase=Phase.ROAM
var phase_time: float=0.0
var elapsed: float=0.0
var position:=Vector2(.54,.42)
var target:=Vector2(.54,.42)
var hover_anchor:=Vector2(.54,.42)
var dodge_from:=Vector2.ZERO
var dodge_to:=Vector2.ZERO
var dodge_control:=Vector2.ZERO
var caught_position:=Vector2.ZERO
var hp: int=4
var claps: int=0
var misses: int=0
var dodges: int=0
var crushes: int=0
var broken_piece: int=-1
var held: bool=false
var hold_clock: float=0.0
var escape_clock: float=0.0
var pending_contact: float=-1.0
var active_remaining: float=0.0
var roam_duration: float=2.3
var stretch_duration: float=.3
var feint: bool=false
var event: String=""
var contact_test: Callable
var stealth_clock: float=0.0
var stun_remaining: float=0.0
var hand_velocity: float=0.0
var perch_targets: Array[Vector2]=[Vector2(.25,.38),Vector2(.44,.35),Vector2(.68,.34),Vector2(.38,.52),Vector2(.79,.45),Vector2(.17,.62)]
var perch_index: int=0
var perch_duration: float=4.0
var next_perch: float=7.0
var rng:=RandomNumberGenerator.new()
var _last_aim:=Vector2(.5,.93)
var _has_aim: bool=false
var _dart_start:=Vector2(.54,.42)
var _waypoint:=Vector2(.7,.3)
var _waypoint_clock: float=0.0

func _init(seed_value: int=0) -> void:
	if seed_value==0: rng.randomize()
	else: rng.seed=seed_value
	next_perch=rng.randf_range(7,11)
	change_phase(Phase.ROAM)

func boss_phase() -> int: return 1 if hp==4 else (2 if hp==3 else 3)
func hover_time() -> float: return [.45,.40,.35][boss_phase()-1]
func sneaking() -> bool: return stealth_clock>=.60
func attack_active() -> bool: return pending_contact>=0 or active_remaining>0

func change_phase(next: Phase) -> void:
	phase=next;phase_time=0
	if next==Phase.ROAM:
		roam_duration=rng.randf_range(5.5,9.0)+boss_phase()-1
		_waypoint_clock=0;_choose_waypoint()
	elif next==Phase.TAUNT or next==Phase.TELEGRAPH:
		hover_anchor=position.clamp(Vector2(.23,.26),Vector2(.77,.58))
	elif next==Phase.PERCHED:
		perch_index=rng.randi_range(0,perch_targets.size()-1);perch_duration=rng.randf_range(3,5)
		_dart_start=position;next_perch=elapsed+rng.randf_range(12,18)
	elif next==Phase.PANIC:
		_waypoint_clock=0;_choose_panic_corner();stealth_clock=0

func _choose_panic_corner() -> void:
	_dart_start=position
	_waypoint=Vector2(.12 if rng.randf()<.5 else .88,rng.randf_range(.13,.25))

func _choose_waypoint() -> void:
	_dart_start=position
	_waypoint=Vector2(rng.randf_range(.22,.78),rng.randf_range(.25,.59))
	if _waypoint.distance_to(position)<.15: _waypoint.x=.8 if position.x<.5 else .2

func in_palms(aim: Vector2) -> bool:
	if contact_test.is_valid(): return contact_test.call(aim,position)
	return ((aim-position)/PALM_RADII).length_squared()<=1.0

func step(delta: float, aim: Vector2, speed: float) -> void:
	event=""
	if phase==Phase.DEAD: return
	hand_velocity=speed
	var remaining: float=delta
	var start_aim: Vector2=_last_aim if _has_aim else aim
	while remaining>.000001:
		var dt: float=minf(remaining,1.0/120)
		remaining-=dt
		var sample_aim: Vector2=start_aim.lerp(aim,1.0-remaining/maxf(delta,.000001))
		_tick(dt,sample_aim)
		if phase==Phase.DEAD: break
	_last_aim=aim;_has_aim=true

func _tick(dt: float, aim: Vector2) -> void:
	elapsed+=dt;phase_time+=dt
	stun_remaining=maxf(0,stun_remaining-dt)
	if aim.distance_to(position)<.18 and hand_velocity<.45:
		stealth_clock+=dt
	else: stealth_clock=0
	if phase in [Phase.ROAM,Phase.TELEGRAPH,Phase.OPENING,Phase.PERCHED] and hand_velocity>STEALTH_SPEED_THRESHOLD and aim.distance_to(position)<.20:
		stealth_clock=0;dodge(aim);_emit("alert")
	match phase:
		Phase.ROAM:
			_waypoint_clock+=dt
			var dart_time: float=.64 if boss_phase()==1 else (.48 if boss_phase()==2 else .36)
			var u: float=clampf(_waypoint_clock/dart_time,0,1)
			position=_dart_start.lerp(_waypoint,smoothstep(0.0,1.0,u))
			if u>=1:
				_waypoint_clock=0;_choose_waypoint()
			if elapsed>=next_perch and phase_time>1:
				change_phase(Phase.PERCHED)
			elif phase_time>=roam_duration: change_phase(Phase.TELEGRAPH)
		Phase.TAUNT,Phase.TELEGRAPH:
			position=hover_anchor+Vector2(sin(elapsed*5)*.002,-sin(minf(phase_time/.3,1.0)*PI)*.008)
			if phase_time>=.3:
				phase=Phase.OPENING;phase_time-=.3;position=hover_anchor
		Phase.OPENING:
			position=hover_anchor+Vector2(sin(elapsed*3)*.0015,cos(elapsed*3)*.001)
			if phase_time>hover_time(): change_phase(Phase.ROAM)
		Phase.DODGE:
			var u: float=1-pow(1-clampf(phase_time/.24,0,1),3)
			position=(1-u)*(1-u)*dodge_from+2*(1-u)*u*dodge_control+u*u*dodge_to
			if phase_time>.35: change_phase(Phase.ROAM)
		Phase.CAUGHT:
			hold_clock+=dt;position=caught_position
			if phase_time>=.25:
				position=(caught_position+Vector2(0,-.065)).clamp(Vector2(.14,.18),Vector2(.86,.64))
				dodge(caught_position);_emit("escape")
		Phase.PERCHED:
			position=_dart_start.lerp(perch_targets[perch_index],smoothstep(0,.4,phase_time))
			if phase_time>perch_duration: change_phase(Phase.ROAM)
		Phase.PANIC:
			_waypoint_clock+=dt
			var u: float=smoothstep(0,.27,_waypoint_clock)
			position=_dart_start.lerp(_waypoint,u)
			if _waypoint_clock>=.27: _waypoint_clock=0;_choose_panic_corner()
			if phase_time>=PANIC_TIME: change_phase(Phase.ROAM)
	# One hit per press, with a 120 ms contact interval instead of one frame.
	if pending_contact>=0:
		pending_contact-=dt
		if pending_contact<0: active_remaining=ACTIVE_TIME+pending_contact
	if active_remaining>0:
		if (phase==Phase.OPENING or (phase==Phase.PERCHED and phase_time>.4)) and in_palms(aim):
			if boss_phase()>1 and not sneaking() and rng.randf()<.5:
				active_remaining=0;pending_contact=-1;misses+=1;stun_remaining=.6
				dodge(aim);event="parry";return
			_connect();return
		active_remaining-=dt
		if active_remaining<=0:
			misses+=1
			if not in_palms(aim): change_phase(Phase.PANIC)
			_emit("miss")

func _emit(value: String) -> void:
	# Keep the meaningful hit if a long frame also crosses a subsequent state edge.
	if event not in ["armor","dead"]: event=value

func press(aim: Vector2, _speed: float) -> String:
	if held or phase==Phase.DEAD or attack_active() or stun_remaining>0: return ""
	held=true;claps+=1;pending_contact=CONTACT_DELAY
	if phase==Phase.ROAM and boss_phase()>1 and not sneaking() and aim.distance_to(position)<.16 and rng.randf()<.5:
		pending_contact=-1;stun_remaining=.6;misses+=1;dodge(aim);event="parry"
	return "swing"

func _connect() -> void:
	active_remaining=0;pending_contact=-1;hp-=1;crushes+=1
	caught_position=position;hold_clock=0
	if hp==0:
		change_phase(Phase.DEAD);event="dead"
	else:
		broken_piece=3-hp
		change_phase(Phase.CAUGHT);event="armor"

func release() -> void: held=false

func dodge(away_from: Vector2, _unused: String="") -> void:
	dodges+=1;dodge_from=position
	var direction: Vector2=position-away_from
	if direction.length()<.02: direction=Vector2.from_angle(rng.randf_range(0,TAU))
	direction=direction.normalized()
	dodge_to=(position+direction*.28).clamp(Vector2(.18,.22),Vector2(.82,.63))
	if dodge_to.distance_to(position)<.12: dodge_to=Vector2(1-position.x,.32)
	dodge_control=(position+dodge_to)*.5+Vector2(-direction.y,direction.x)*.08
	change_phase(Phase.DODGE);_emit("dodge")
