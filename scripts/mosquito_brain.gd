class_name MosquitoBrain
extends RefCounted
## Catching depends on palm alignment at contact, without a visible aiming widget.
enum Phase { ROAM, TAUNT, TELEGRAPH, OPENING, DODGE, CAUGHT, DEAD }
const CATCH_RADIUS: float = .035
const FAST_APPROACH: float = 1.15
const OPENING_TIME: float = .30
const RELEASE_GRACE: float = .25
const CONTACT_DELAY: float = .065
const FINISH_CLAPS: int = 5
var phase: Phase = Phase.ROAM
var phase_time: float = 0.0
var elapsed: float = 0.0
var target := Vector2(.54, .42)
var position := Vector2(.54, .42)
var dodge_from := Vector2.ZERO
var dodge_to := Vector2.ZERO
var dodge_control := Vector2.ZERO
var caught_position := Vector2.ZERO
var claps: int = 0
var dodges: int = 0
var crushes: int = 0
var held: bool = false
var escape_clock: float = 0.0
var hold_clock: float = 0.0
var last_clap: float = -10.0
var pending_contact: float = -1.0
var spam: bool = false
var roam_duration: float = 3.8
var rest_duration: float = 1.1
var stretch_duration: float = .55
var feint: bool = false
var hover_anchor := Vector2(.54, .42)
var message: String = ""
var event: String = ""
var rng := RandomNumberGenerator.new()

func _init(seed_value: int = 0) -> void:
	if seed_value == 0: rng.randomize()
	else: rng.seed = seed_value
	roam_duration = rng.randf_range(2.8, 4.5)

func change_phase(next: Phase) -> void:
	phase = next
	phase_time = 0
	if next == Phase.ROAM:
		roam_duration = rng.randf_range(2.5, 4.8)
	elif next == Phase.TAUNT:
		hover_anchor = position.clamp(Vector2(.23, .26), Vector2(.77, .58))
		rest_duration = rng.randf_range(.80, 1.55)
		stretch_duration = rng.randf_range(.55, .80)
		feint = rng.randf() < .30

func in_palms(aim: Vector2) -> bool:
	var difference: Vector2 = aim - position
	return pow(difference.x / .034, 2) + pow(difference.y / .049, 2) <= 1.0

func step(delta: float, aim: Vector2, speed: float) -> void:
	event = ""
	if phase == Phase.DEAD: return
	elapsed += delta
	phase_time += delta
	# Resolve boundaries before contact, including frames that span the end of a rest.
	if phase == Phase.TELEGRAPH and not feint and phase_time >= stretch_duration:
		phase_time -= stretch_duration
		phase = Phase.OPENING
		position = hover_anchor
	elif phase == Phase.OPENING and phase_time > OPENING_TIME:
		change_phase(Phase.ROAM)
	if pending_contact >= 0:
		pending_contact -= delta
		if pending_contact < 0:
			resolve_contact(aim, speed)
			if phase == Phase.DEAD: return
	if phase == Phase.CAUGHT:
		position = aim
		caught_position = aim
		hold_clock += delta
		if not held: escape_clock += delta
		if escape_clock > RELEASE_GRACE: escape()
		return
	if phase == Phase.DODGE:
		var u: float = clampf((phase_time - .018) / .24, 0.0, 1.0)
		var t: float = 1.0 - pow(1.0 - u, 4)
		position = (1-t)*(1-t)*dodge_from + 2*(1-t)*t*dodge_control + t*t*dodge_to
		if phase_time > .52: change_phase(Phase.ROAM)
		return
	if speed > FAST_APPROACH and aim.distance_to(position) < .16:
		dodge(aim)
		return
	match phase:
		Phase.ROAM:
			var t: float = elapsed
			target = Vector2(.5 + sin(t*.91)*.225 + sin(t*2.31)*.07, .405 + cos(t*1.23)*.125 + sin(t*2.61)*.045)
			position = position.lerp(target, 1.0-exp(-delta*4.2))
			var comfortable: bool = phase_time > 1.35 and aim.distance_to(position) < .14 and speed < .28
			if phase_time > roam_duration or comfortable: change_phase(Phase.TAUNT)
		Phase.TAUNT:
			position = hover_anchor + Vector2(sin(elapsed*5.1)*.006, cos(elapsed*4.3)*.004)
			if phase_time > rest_duration: change_phase(Phase.TELEGRAPH)
		Phase.TELEGRAPH:
			position = hover_anchor + Vector2(sin(phase_time*4.0)*.008, -.009*sin(phase_time*PI/stretch_duration))
			if feint and phase_time > stretch_duration*.73:
				dodge(aim)
			elif phase_time > stretch_duration:
				change_phase(Phase.OPENING)
				position = hover_anchor
		Phase.OPENING:
			if phase_time > OPENING_TIME: change_phase(Phase.ROAM)

func press(_aim: Vector2, _speed: float) -> String:
	if phase == Phase.DEAD or held: return ""
	claps += 1
	held = true
	spam = elapsed - last_clap < .32
	last_clap = elapsed
	pending_contact = CONTACT_DELAY
	return "swing"

func resolve_contact(aim: Vector2, speed: float) -> void:
	if phase == Phase.CAUGHT:
		crushes += 1
		escape_clock = 0
		hold_clock = 0
		if crushes >= FINISH_CLAPS:
			change_phase(Phase.DEAD)
			event = "dead"
		else: event = "crush"
		return
	if phase == Phase.OPENING and in_palms(aim) and speed < FAST_APPROACH and not spam:
		caught_position = position
		change_phase(Phase.CAUGHT)
		crushes = 1
		escape_clock = 0
		hold_clock = 0
		event = "caught"
		return
	dodge(aim)
	event = "miss"

func release() -> void:
	held = false

func escape() -> void:
	crushes = 0
	dodge(position + Vector2(.001, .001))
	event = "escape"

func dodge(away_from: Vector2, _unused: String = "") -> void:
	if phase == Phase.DODGE and phase_time < .12: return
	dodges += 1
	dodge_from = position
	var direction: Vector2 = position - away_from
	if direction.length() < .05: direction = Vector2.from_angle(rng.randf_range(0, TAU))
	direction = direction.normalized()
	dodge_to = (position + direction*rng.randf_range(.24,.38)).clamp(Vector2(.14,.20),Vector2(.86,.68))
	if dodge_to.distance_to(position) < .14:
		dodge_to = Vector2(1.0-position.x, .28+rng.randf()*.26)
	var offset := Vector2(-direction.y,direction.x)*rng.randf_range(-.12,.12)
	dodge_control = ((position+dodge_to)*.5+offset).clamp(Vector2(.10,.17),Vector2(.90,.70))
	change_phase(Phase.DODGE)
	event = "dodge"
