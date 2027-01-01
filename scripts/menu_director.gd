class_name MenuDirector
extends RefCounted
enum Stage { TOUR, SWAT, REVEAL, IDLE }
const ACTIONS: Array[String] = ["start","options","creator","exit"]
const ROUTE: Array[String] = ["logo","start","orbit","options","creator","exit"]
const INLINE: Array[String] = ["sound","graphics","motion","github"]
static var prop_rects: Dictionary[String,Rect2] = {}
static var prop_anchors: Dictionary[String,Vector2] = {}
var stage: Stage = Stage.TOUR
var page: String = "menu"
var targets: Array[String] = ACTIONS.duplicate()
var route: Array[String] = ROUTE.duplicate()
var route_index: int = 0
var clock: float = 0.0
var route_clock: float = 0.0
var position := Vector2(.37,.28)
var origin := Vector2(.37,.28)
var landed: bool = false
var landing_action: String = ""
var selected: String = ""
var hit_position := Vector2.ZERO
var contact_clock: float = -1.0
var event: String = ""
var hand_lower: float = 0.0
var residue: Dictionary[String,Array] = {}

static func button_rect(action: String, viewport: Vector2) -> Rect2:
	if prop_rects.has(action):
		var r: Rect2 = prop_rects[action]
		return Rect2(r.position*viewport,r.size*viewport)
	var index: int = ACTIONS.find(action)
	if index<0: return Rect2()
	return Rect2(Vector2(viewport.x*.078,viewport.y*(.465+index*.078)),Vector2(viewport.x*.245,viewport.y*.061))

static func button_anchor(action: String, viewport: Vector2) -> Vector2:
	return prop_anchors.get(action,button_rect(action,viewport).get_center()/viewport)

func is_busy() -> bool:
	return stage==Stage.SWAT

func configure_page(value: String) -> void:
	page=value
	var entries: Array=ACTIONS if page=="menu" else (["sound","graphics","motion","back"] if page=="options" else (["github","back"] if page=="creator" else []))
	targets.assign(entries)
	route.assign(ROUTE if page=="menu" else targets)
	route_index=0;route_clock=0;clock=0
	landed=false;landing_action="";contact_clock=-1
	origin=position

func reset() -> void:
	configure_page("menu")
	stage=Stage.TOUR;selected="";hand_lower=0
	position=Vector2(.37,.28);origin=position

func resume_tour() -> void:
	stage=Stage.TOUR if not route.is_empty() else Stage.IDLE
	clock=0;route_clock=0;origin=position;landed=false;hand_lower=0

func request_swat() -> void:
	if stage==Stage.TOUR: contact_clock=MosquitoBrain.CONTACT_DELAY

func record_residue(action: String) -> void:
	var hits: Array = residue.get(action,[])
	var index: int = hits.size()
	var radius: float = 0.0 if index==0 else minf(.95,.43+.065*index)
	var angle: float = index*2.399963
	hits.append({"id":index,"offset":Vector2(cos(angle),sin(angle))*radius,"angle":index*.731})
	residue[action]=hits

func step(delta: float, aim: Vector2, viewport: Vector2) -> void:
	event="";clock+=delta
	if stage==Stage.SWAT:
		hand_lower=smoothstep(.18,.42,clock)*.35
		if selected in INLINE:
			position=hit_position+Vector2(sin(clock*PI/.4)*.012,-smoothstep(.10,.40,clock)*.055)
			if clock>=.40:
				route_index=(route_index+1)%route.size();resume_tour()
		return
	if stage!=Stage.TOUR or route.is_empty(): return
	advance_tour(delta,viewport)
	if contact_clock<0: return
	contact_clock-=delta
	if contact_clock>=0: return
	# The visible insect and the clap must both be on the same target now.
	var r: Rect2=button_rect(landing_action,viewport)
	var d: Vector2=aim-position
	# The insect identifies its prop; a palm covering it may straddle the prop edge.
	var valid: bool=landed and landing_action in targets and r.has_point(position*viewport)
	if valid and pow(d.x/.034,2)+pow(d.y/.049,2)<=1:
		selected=landing_action;hit_position=aim
		if selected in ACTIONS: record_residue(selected)
		stage=Stage.SWAT;clock=0;event="hit"
	else: event="miss"

func advance_tour(delta: float, viewport: Vector2) -> void:
	route_clock+=delta
	var entry: String=route[route_index]
	var destination: Vector2=Vector2(.24,.15) if entry=="logo" else (Vector2(.58,.35) if entry=="orbit" else button_anchor(entry,viewport))
	var flying: float=clampf(route_clock/.70,0,1)
	if flying<1:
		var t: float=smoothstep(0,1,flying)
		position=origin.lerp(destination,t)+Vector2(sin(PI*t)*.035,-sin(PI*t)*.055)
		landed=false;landing_action=""
	else:
		landed=entry in targets
		landing_action=entry if landed else ""
		position=destination+(Vector2(sin(clock*7)*.0008,cos(clock*9)*.0007) if landed else Vector2(cos(clock*3.4)*.035,sin(clock*3.4)*.02))
	if route_clock>(2.65 if landed else 1.8):
		origin=position;route_index=(route_index+1)%route.size();route_clock=0
		landed=false;landing_action=""
