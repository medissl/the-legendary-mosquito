extends RefCounted
## Six hours at x10 = 2160 active real seconds (36 minutes).
const WINDOW_SECONDS: float = 6.0*60.0*60.0
var game_seconds: float = 0.0
var heat: float = 0.0
var lock_remaining: float = 0.0
var fatigue_event: bool = false

func step(delta: float, multiplier: float) -> void:
	game_seconds = minf(WINDOW_SECONDS,game_seconds+delta*maxf(0,multiplier))
	var locked_time: float=minf(delta,lock_remaining)
	lock_remaining = maxf(0,lock_remaining-delta)
	heat = maxf(0,heat-locked_time*.65-(delta-locked_time)*.28)

func try_clap() -> bool:
	if lock_remaining>0: return false
	heat = minf(1,heat+.085)
	if heat>=.995: overheat()
	return true

func miss() -> void:
	heat = minf(1,heat+.015)
	if heat>=.995: overheat()

func overheat() -> void:
	if lock_remaining<=0: fatigue_event=true
	lock_remaining=.65

func deadline_reached() -> bool:
	return game_seconds>=WINDOW_SECONDS

func urgency() -> float:
	return smoothstep(4.5*3600.0,5.0*3600.0,game_seconds)

func sleepiness() -> float:
	return smoothstep(5.0*3600.0,WINDOW_SECONDS,game_seconds)

func clock_text() -> String:
	var minutes: int = (21*60+int(game_seconds/60))%(24*60)
	var hour: int = minutes/60
	return "%d:%02d %s"%[12 if hour%12==0 else hour%12,minutes%60,"AM" if hour<12 else "PM"]
