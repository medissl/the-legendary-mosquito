extends CanvasLayer
signal transition_completed
signal hit_stop_finished
const DURATION: float=.75
var busy: bool=false
var elapsed: float=0.0
var reduced_motion: bool=false
var impact_freeze: bool=true
var origin:=Vector2(.5,.5)
var _action: Callable
var _swapped: bool=false
var _whooshed: bool=false
var _pause_restored: bool=true
var _previous_pause: bool=false
var previous_scene: ImageTexture
var combat_deadline: int=0
var combat_previous_pause: bool=false
@onready var overlay: ColorRect=$Overlay
@onready var word: Label=$ImpactWord
@onready var slap: AudioStreamPlayer=$Slap
@onready var wind: AudioStreamPlayer=$Wind

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	layer=100
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.hide();word.hide()
	var face:=SystemFont.new();face.font_names=PackedStringArray(["Impact"])
	word.add_theme_font_override("font",face)
	word.add_theme_font_size_override("font_size",56)
	word.add_theme_color_override("font_color",Color("fff1d5"))
	word.add_theme_color_override("font_outline_color",Color("142735"))
	word.add_theme_constant_override("outline_size",6)
	var bus: int=AudioServer.get_bus_index("ClapTransition")
	if bus<0:
		AudioServer.add_bus();bus=AudioServer.bus_count-1
		AudioServer.set_bus_name(bus,"ClapTransition")
		AudioServer.set_bus_send(bus,"Master")
		var bass:=AudioEffectEQ6.new()
		bass.set_band_gain_db(0,2.0);bass.set_band_gain_db(1,3.5);bass.set_band_gain_db(2,1.5)
		AudioServer.add_bus_effect(bus,bass)
	slap.bus="ClapTransition";slap.volume_db=-8

func change_scene(target_scene_path: String, origin_screen_pos: Vector2=Vector2(-1,-1)) -> bool:
	if not ResourceLoader.exists(target_scene_path,"PackedScene"):
		push_error("Scene transition target does not exist: "+target_scene_path)
		return false
	return change_action(_swap_file.bind(target_scene_path),origin_screen_pos)

func _swap_file(path: String) -> void:
	var result: Error=get_tree().change_scene_to_file(path)
	if result!=OK: push_error("Could not change scene: "+path)

func change_action(action: Callable, origin_screen_pos: Vector2=Vector2(-1,-1)) -> bool:
	if busy or not action.is_valid(): return false
	if combat_deadline>0:
		get_tree().paused=combat_previous_pause;combat_deadline=0
	previous_scene=null
	if DisplayServer.get_name()!="headless":
		var frame: Image=get_viewport().get_texture().get_image()
		if frame!=null and not frame.is_empty(): previous_scene=ImageTexture.create_from_image(frame)
	var size: Vector2=get_viewport().get_visible_rect().size
	origin=Vector2(.5,.5) if origin_screen_pos.x<0 else (origin_screen_pos/size).clamp(Vector2.ZERO,Vector2.ONE)
	_action=action;busy=true;elapsed=0;_swapped=false;_whooshed=false
	_previous_pause=get_tree().paused
	_pause_restored=reduced_motion or not impact_freeze
	if not _pause_restored: get_tree().paused=true
	overlay.mouse_filter=Control.MOUSE_FILTER_STOP
	overlay.show();word.visible=not reduced_motion
	word.text="CLAP!"
	word.reset_size()
	word.pivot_offset=word.size*.5
	word.position=(origin*size-word.size*.5).clamp(Vector2(12,12),size-word.size-Vector2(12,12))
	word.rotation=-.105
	slap.play()
	update_material()
	return true

func hit_stop(seconds: float=.10) -> void:
	if busy: return
	if combat_deadline==0: combat_previous_pause=get_tree().paused
	combat_deadline=Time.get_ticks_msec()+int(seconds*1000)
	get_tree().paused=true

func _process(delta: float) -> void:
	if combat_deadline>0 and Time.get_ticks_msec()>=combat_deadline:
		combat_deadline=0;get_tree().paused=combat_previous_pause;hit_stop_finished.emit()
	if not busy: return
	elapsed+=delta
	if not _pause_restored and elapsed>=.12:
		get_tree().paused=_previous_pause;_pause_restored=true
	if elapsed>=.15 and not _whooshed:
		wind.play();_whooshed=true
	if elapsed>=.15 and not _swapped:
		_swapped=true
		get_tree().paused=false
		if _action.is_valid(): _action.call()
	if elapsed>=DURATION:
		busy=false
		overlay.hide();word.hide()
		overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
		previous_scene=null
		(overlay.material as ShaderMaterial).set_shader_parameter("previous_scene",null)
		_action=Callable()
		if not _pause_restored: get_tree().paused=_previous_pause
		transition_completed.emit()
		return
	var scale_value: float=lerpf(.65,1.17,1-pow(1-clampf(elapsed/.065,0,1),3)) if elapsed<.065 else lerpf(1.17,1.0,smoothstep(.065,.15,elapsed))
	word.scale=Vector2.ONE*scale_value
	word.modulate.a=1-smoothstep(.11,.18,elapsed)
	word.visible=elapsed<.18 and not reduced_motion
	update_material()

func update_material() -> void:
	var material:=overlay.material as ShaderMaterial
	var size: Vector2=get_viewport().get_visible_rect().size
	material.set_shader_parameter("elapsed",elapsed)
	material.set_shader_parameter("clap_uv",origin)
	material.set_shader_parameter("aspect",size.x/size.y)
	material.set_shader_parameter("reduced_motion",reduced_motion)
	material.set_shader_parameter("previous_scene",previous_scene)
	material.set_shader_parameter("has_previous",previous_scene!=null)
