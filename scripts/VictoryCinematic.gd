extends CanvasLayer
## Independent real-time story clock: slow world time never slows the edit, audio or skip gate.
signal replay_requested
signal menu_requested
signal celebration_started
const FLY: PackedScene=preload("res://assets/models/mosquito.glb")
const ROOM: PackedScene=preload("res://assets/models/room.glb")
const Dioramas=preload("res://scripts/victory_dioramas.gd")
const Visuals=preload("res://scripts/room_visuals.gd")
const FALL_END: float=8.0
const MEMORIES_START: float=9.5
const MEMORIES_END: float=26.5
const PAPA_CUE: float=22.2
const TEAR_START: float=26.9
const CELEBRATION: float=30.0
@export var unlock_path: String="user://victory_history.cfg"
var stats: Dictionary={"clock":"9:00 PM","claps":0}
var reduced_motion: bool=false
var source_camera:=Transform3D(Basis.IDENTITY,Vector3(0,1.57,2.75))
var hit_position:=Vector3(0,1.3,.65)
var elapsed: float=0.0
var allow_skip: bool=false
var celebrating: bool=false
var stage_index: int=0
var last_tick: int=0
var touched_down: bool=false
var chime_played: bool=false
var exit_requested: bool=false
var world_view: SubViewport
var dream_view: SubViewport
var scene_camera: Camera3D
var fallen: Node3D
var head: Node3D
var eye: Node3D
var tear: MeshInstance3D
var tear_light: OmniLight3D
var landing:=Vector3.ZERO
var story: Node3D
var room_image: TextureRect
var dream_image: TextureRect
var overlay: Control
var buttons: HBoxContainer
var confetti: GPUParticles2D
var tracks: Dictionary[String,AudioStreamPlayer]={}
var room_effect: ShaderMaterial
var dream_effect: ShaderMaterial

class StoryOverlay:
	extends Control
	var film: Node
	var face: SystemFont
	var mono: SystemFont
	func _ready() -> void:
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		face=SystemFont.new();face.font_names=PackedStringArray(["Impact"])
		mono=SystemFont.new();mono.font_names=PackedStringArray(["Consolas"])
	func centered(value: String,y: float,px: int,color: Color,font: Font=null) -> void:
		var f: Font=mono if font==null else font
		var width: float=f.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
		draw_string(f,Vector2((size.x-width)*.5,y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)
	func _draw() -> void:
		var t: float=film.elapsed
		var ink:=Color("132832");var cream:=Color("fff1d5")
		var bar: float=size.y*.095*(1-smoothstep(film.CELEBRATION,film.CELEBRATION+.4,t))
		draw_rect(Rect2(0,0,size.x,bar),Color("091219"));draw_rect(Rect2(0,size.y-bar,size.x,bar),Color("091219"))
		if film.allow_skip and t>=2 and not film.celebrating:
			draw_string(mono,Vector2(size.x-246,size.y-27),"Skip [SPACE / CLICK]",HORIZONTAL_ALIGNMENT_LEFT,-1,16,cream)
		if t>=film.PAPA_CUE and t<film.MEMORIES_END-.25:
			var pop: float=clampf((t-film.PAPA_CUE)/.35,0,1)
			var bounce: float=1+2.70158*pow(pop-1,3)+1.70158*pow(pop-1,2)
			var center:=Vector2(size.x*.68,size.y*.37)
			draw_set_transform(center,0,Vector2.ONE*bounce)
			draw_style_box(bubble_style(),Rect2(-110,-42,220,84))
			draw_colored_polygon(PackedVector2Array([Vector2(-35,39),Vector2(-61,75),Vector2(-7,40)]),cream)
			draw_string(mono,Vector2(-76,12),"Papa...",HORIZONTAL_ALIGNMENT_LEFT,-1,33,ink)
			draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		if film.tear.visible:
			var glint: float=pow(maxf(0,sin((t-film.TEAR_START)*PI*1.4)),16)
			var p: Vector2=film.scene_camera.unproject_position(film.tear.position+Vector3(.002,.002,.003))
			p*=size/Vector2(film.world_view.size)
			draw_line(p-Vector2(7,0)*glint,p+Vector2(7,0)*glint,Color(cream,glint),1.5,true)
			draw_line(p-Vector2(0,10)*glint,p+Vector2(0,10)*glint,Color(cream,glint),1.5,true)
		if not film.celebrating: return
		var u: float=clampf((t-film.CELEBRATION)/.40,0,1)
		var bounce: float=1+2.70158*pow(u-1,3)+1.70158*pow(u-1,2)
		var w: float=minf(610,size.x*.65);var y: float=lerpf(-140,size.y*.235,bounce)
		var ribbon:=PackedVector2Array([Vector2(-w*.5-22,-43),Vector2(-w*.5,-8),Vector2(-w*.5-22,43),Vector2(w*.5+22,43),Vector2(w*.5,8),Vector2(w*.5+22,-43)])
		draw_set_transform(Vector2(size.x*.5+5,y+8),-.025,Vector2.ONE);draw_colored_polygon(ribbon,Color("682f3c"))
		draw_set_transform(Vector2(size.x*.5,y),-.025,Vector2.ONE);draw_colored_polygon(ribbon,Color("edbf64"))
		draw_string(face,Vector2(-147,25),"VICTORY!",HORIZONTAL_ALIGNMENT_LEFT,-1,72,ink)
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
		var card:=Rect2(size.x*.5-220,size.y*.385,440,150)
		var s:=StyleBoxFlat.new();s.bg_color=Color(.025,.065,.085,.94);s.corner_radius_top_left=5;s.corner_radius_bottom_right=5
		draw_style_box(s,card)
		centered("TIME ON CLOCK   "+str(film.stats.clock),card.position.y+37,18,cream)
		centered("TOTAL CLAPS     "+str(film.stats.claps),card.position.y+74,18,cream)
		centered("THE LEGEND HAS FALLEN",card.position.y+119,19,Color("edbf64"))
	func bubble_style() -> StyleBoxFlat:
		var s:=StyleBoxFlat.new();s.bg_color=Color("fff1d5");s.border_color=Color("683e44")
		s.set_border_width_all(3);s.set_corner_radius_all(19);return s

func _ready() -> void:
	process_mode=Node.PROCESS_MODE_ALWAYS
	var history:=ConfigFile.new()
	if history.load(unlock_path)==OK: allow_skip=bool(history.get_value("ending","completed",false))
	Engine.time_scale=.18
	last_tick=Time.get_ticks_usec()
	world_view=make_view("Bedroom",Vector2i(1280,720));dream_view=make_view("Memories",Vector2i(1024,576))
	var bedroom:=Node3D.new();world_view.add_child(bedroom)
	var room:=ROOM.instantiate() as Node3D;bedroom.add_child(room);Visuals.surfaces(room);Visuals.lighting(bedroom)
	var room_details:=preload("res://scripts/environment_detail.gd").new();room_details.clock_text=str(stats.clock);bedroom.add_child(room_details)
	scene_camera=Camera3D.new();scene_camera.near=.003;scene_camera.fov=58;world_view.add_child(scene_camera);scene_camera.global_transform=source_camera;scene_camera.current=true
	fallen=FLY.instantiate() as Node3D;world_view.add_child(fallen);fallen.scale=Vector3.ONE*.60;fallen.position=hit_position
	head=fallen.find_child("Head",true,false) as Node3D
	eye=fallen.find_child("Eye*",true,false) as Node3D
	landing=Vector3(clampf(hit_position.x,-.95,.95),.082,clampf(hit_position.z,-.25,1.20))
	# Match the final body's lowest mesh point to the existing rug, rather than floating it.
	fallen.rotation=Vector3(.20,.18 if reduced_motion else 2.4,1.22)
	var lowest: float=INF
	for geometry in fallen.find_children("*","MeshInstance3D",true,false):
		var bounds: AABB=geometry.get_aabb()
		for i in range(8): lowest=minf(lowest,geometry.to_global(bounds.get_endpoint(i)).y-fallen.position.y)
	landing.y=.018-lowest
	fallen.rotation=Vector3.ZERO
	var key:=OmniLight3D.new();key.light_color=Color("ffcf9c");key.light_energy=1.8;key.omni_range=2.5;key.position=landing+Vector3(.45,.65,.6);world_view.add_child(key)
	var droplet:=SphereMesh.new();droplet.radius=.0018;droplet.height=.006;droplet.radial_segments=20;droplet.rings=12
	tear=MeshInstance3D.new();tear.mesh=droplet
	var water:=StandardMaterial3D.new();water.albedo_color=Color("acddec");water.metallic=.35;water.roughness=.08;water.emission_enabled=true;water.emission=Color("8dcadd");water.emission_energy_multiplier=.16
	tear.material_override=water;world_view.add_child(tear);tear.hide()
	tear_light=OmniLight3D.new();tear_light.light_color=Color("d7f7ff");tear_light.light_energy=0;tear_light.omni_range=.06;world_view.add_child(tear_light)
	story=Dioramas.new();dream_view.add_child(story)
	room_image=make_image(world_view);room_effect=ShaderMaterial.new();room_effect.shader=preload("res://shaders/victory_room.gdshader");room_image.material=room_effect
	dream_image=make_image(dream_view);dream_effect=ShaderMaterial.new();dream_effect.shader=preload("res://shaders/victory_dream.gdshader");dream_image.material=dream_effect
	dream_effect.set_shader_parameter("reduced_motion",reduced_motion)
	overlay=StoryOverlay.new();overlay.film=self;overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(overlay)
	build_confetti();build_buttons();build_audio()
	tracks.lament.play()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	last_tick=Time.get_ticks_usec()
	update_timeline()

func make_view(label: String,size: Vector2i) -> SubViewport:
	var view:=SubViewport.new();view.name=label;view.size=size;view.own_world_3d=true
	view.handle_input_locally=false;view.gui_disable_input=true;view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	if RenderingServer.get_current_rendering_method()!="gl_compatibility": view.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA
	add_child(view);return view

func make_image(view: SubViewport) -> TextureRect:
	var image:=TextureRect.new();image.texture=view.get_texture();image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	image.mouse_filter=Control.MOUSE_FILTER_IGNORE;image.stretch_mode=TextureRect.STRETCH_SCALE;add_child(image);return image

func build_audio() -> void:
	for entry in [["lament","victory_lament",-13],["fanfare","victory_fanfare",-10],["thud","impact_thud",-6],["scratch","record_scratch",-11],["chime","baby_chime",-16]]:
		var player:=AudioStreamPlayer.new();player.stream=load("res://assets/audio/"+entry[1]+".wav");player.volume_db=entry[2]
		player.process_mode=Node.PROCESS_MODE_ALWAYS;add_child(player);tracks[entry[0]]=player
	tracks.lament.stream=preload("res://assets/audio/victory_user_choir.ogg")
	tracks.lament.volume_db=-11

func build_confetti() -> void:
	confetti=GPUParticles2D.new();confetti.amount=130;confetti.lifetime=2.6;confetti.one_shot=true;confetti.explosiveness=.98;confetti.emitting=false
	var p:=ParticleProcessMaterial.new();p.direction=Vector3(0,1,0);p.spread=76;p.initial_velocity_min=130;p.initial_velocity_max=390
	p.gravity=Vector3(0,210,0);p.angular_velocity_min=-260;p.angular_velocity_max=260;p.scale_min=4;p.scale_max=9
	p.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX;p.emission_box_extents=Vector3(470,3,0)
	var colors:=Gradient.new();colors.set_color(0,Color("ee765e"));colors.set_color(1,Color("83c8ce"));colors.add_point(.32,Color("f3ce6f"));colors.add_point(.65,Color("c998d5"))
	var texture:=GradientTexture1D.new();texture.gradient=colors;p.color_initial_ramp=texture
	confetti.process_material=p;add_child(confetti)

func build_buttons() -> void:
	buttons=HBoxContainer.new();buttons.add_theme_constant_override("separation",16);add_child(buttons);buttons.hide()
	for entry in [["Play Again",replay_requested],["Main Menu",menu_requested]]:
		var b:=Button.new();b.text=entry[0];b.custom_minimum_size=Vector2(205,48);b.focus_mode=Control.FOCUS_NONE
		var font:=SystemFont.new();font.font_names=PackedStringArray(["Consolas"]);b.add_theme_font_override("font",font);b.add_theme_font_size_override("font_size",18)
		var style:=StyleBoxFlat.new();style.bg_color=Color("edd5a0");style.content_margin_left=18;style.content_margin_right=18
		var hover:=style.duplicate() as StyleBoxFlat;hover.bg_color=Color("edbf64")
		b.add_theme_stylebox_override("normal",style);b.add_theme_stylebox_override("hover",hover);b.add_theme_stylebox_override("pressed",hover)
		b.add_theme_color_override("font_color",Color("132832"));b.add_theme_color_override("font_hover_color",Color("132832"))
		b.pressed.connect(_leave.bind(entry[1]));buttons.add_child(b)

func _leave(destination: Signal) -> void:
	if exit_requested: return
	exit_requested=true
	for b in buttons.get_children(): b.disabled=true
	Engine.time_scale=1.0
	destination.emit()

func _process(_delta: float) -> void:
	var now: int=Time.get_ticks_usec()
	elapsed+=maxf(0,float(now-last_tick)/1000000.0);last_tick=now
	update_timeline()

func update_timeline() -> void:
	stage_index=0 if elapsed<FALL_END else (1 if elapsed<MEMORIES_START else (2 if elapsed<MEMORIES_END else (3 if elapsed<CELEBRATION else 4)))
	if elapsed>=FALL_END and not touched_down:
		touched_down=true;tracks.thud.play()
	if elapsed>=PAPA_CUE and not chime_played:
		chime_played=true;tracks.chime.play()
	if elapsed>=CELEBRATION and not celebrating: celebrate()
	var fall: float=clampf(elapsed/FALL_END,0,1)
	fallen.position=hit_position.lerp(landing,fall*fall)
	if not reduced_motion: fallen.position+=Vector3(sin(fall*TAU)*.10,sin(fall*PI)*.035,sin(fall*PI)*.08)
	fallen.rotation=Vector3(.20*fall,fall*(.18 if reduced_motion else 2.4),fall*1.22)
	if not reduced_motion: fallen.rotation+=Vector3(.6,3.2,2.2)*sin(fall*PI)
	var focus: Vector3=head.global_position if head!=null else fallen.position
	var macro: Vector3=focus+Vector3(.068,.032,.11)
	if elapsed<FALL_END:
		var orbit: float=sin(fall*PI)*.35 if not reduced_motion else 0.0
		scene_camera.position=source_camera.origin.lerp(fallen.position+Vector3(.43+orbit,.38,.83),smoothstep(0,FALL_END,elapsed))
		scene_camera.fov=lerpf(58,40,smoothstep(0,FALL_END,elapsed))
		scene_camera.look_at(fallen.position)
	elif elapsed<MEMORIES_START:
		var dive: float=smoothstep(FALL_END,MEMORIES_START-.25,elapsed)
		scene_camera.position=(landing+Vector3(.43,.38,.83)).lerp(macro,dive);scene_camera.fov=lerpf(40,50,dive);scene_camera.look_at(focus)
	elif elapsed<CELEBRATION:
		scene_camera.position=macro;scene_camera.look_at(focus)
	else:
		var pull: float=smoothstep(CELEBRATION,CELEBRATION+.6,elapsed)
		scene_camera.position=macro.lerp(landing+Vector3(.55,.48,1.05),pull)
		scene_camera.fov=lerpf(50,58,pull)
		scene_camera.look_at(focus.lerp(landing+Vector3(.65,.10,0),pull))
	var dream_opacity: float=smoothstep(MEMORIES_START-.65,MEMORIES_START,elapsed)*(1-smoothstep(MEMORIES_END-.2,MEMORIES_END+.4,elapsed))
	dream_image.visible=dream_opacity>.001
	dream_effect.set_shader_parameter("dissolve",dream_opacity)
	dream_effect.set_shader_parameter("ripple",sin(clampf((elapsed-(MEMORIES_START-.65))/.85,0,1)*PI)*.85)
	dream_effect.set_shader_parameter("dream_time",elapsed)
	if elapsed>=MEMORIES_START-.65 and elapsed<MEMORIES_END+.4: story.update_story(maxf(0,elapsed-MEMORIES_START),reduced_motion)
	var memory_flash: float=0.0
	if not reduced_motion:
		for cut in [MEMORIES_START+4.4,MEMORIES_START+8.8,PAPA_CUE]: memory_flash=maxf(memory_flash,1-smoothstep(0.0,.25,absf(elapsed-cut)))
	dream_effect.set_shader_parameter("memory_flash",memory_flash)
	dream_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS if dream_image.visible else SubViewport.UPDATE_DISABLED
	world_view.render_target_update_mode=SubViewport.UPDATE_DISABLED if dream_opacity>=.999 else SubViewport.UPDATE_ALWAYS
	room_effect.set_shader_parameter("blur",0.0 if reduced_motion else (1.0 if not celebrating else .15))
	room_effect.set_shader_parameter("vignette",.48 if not celebrating else .20)
	tear.visible=elapsed>=TEAR_START and elapsed<CELEBRATION+.6
	if tear.visible:
		var eye_pos: Vector3=eye.global_position if eye!=null else focus
		var u: float=smoothstep(TEAR_START,CELEBRATION-.15,elapsed)
		var outward: Vector3=(scene_camera.position-eye_pos).normalized()
		tear.position=eye_pos+outward*.013+Vector3(.001,-.001-u*.008,0)
		tear.scale=Vector3.ONE*minf(1,u*5)
		tear_light.position=tear.position+Vector3(.008,.006,.012);tear_light.light_energy=pow(maxf(0,sin(u*PI*3)),12)*.35
	else: tear_light.light_energy=0
	var screen: Vector2=get_viewport().get_visible_rect().size
	buttons.position=Vector2((screen.x-426)*.5,screen.y*.72)
	confetti.position=Vector2(screen.x*.5,0)
	overlay.queue_redraw()

func celebrate() -> void:
	celebrating=true;elapsed=maxf(elapsed,CELEBRATION);Engine.time_scale=1.0
	tracks.lament.stop();tracks.chime.stop();tracks.scratch.play()
	var fanfare_delay:=get_tree().create_timer(.18,true,false,true)
	fanfare_delay.timeout.connect(func(): if is_instance_valid(self) and not exit_requested: tracks.fanfare.play())
	buttons.show()
	if not reduced_motion: confetti.restart();confetti.emitting=true
	var history:=ConfigFile.new();history.load(unlock_path);history.set_value("ending","completed",true)
	var result: Error=history.save(unlock_path)
	if result!=OK: push_warning("Could not save cinematic skip unlock: "+error_string(result))
	celebration_started.emit()

func _unhandled_input(event: InputEvent) -> void:
	if celebrating or not allow_skip or elapsed<2: return
	var key: bool=event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_SPACE
	var click: bool=event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT
	if key or click:
		elapsed=CELEBRATION;update_timeline();get_viewport().set_input_as_handled()

func _exit_tree() -> void:
	Engine.time_scale=1.0
	for player in tracks.values(): player.stop()
