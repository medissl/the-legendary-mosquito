extends Node3D

const Brain = preload("res://scripts/mosquito_brain.gd")
const Hud = preload("res://scripts/hud.gd")
const Visuals = preload("res://scripts/room_visuals.gd")
const RoomDetails = preload("res://scripts/environment_detail.gd")
const Menu = preload("res://scripts/menu_director.gd")
const HandContact = preload("res://scripts/hand_contact.gd")
const HandPose = preload("res://scripts/hand_pose.gd")
const Nightstand = preload("res://scripts/nightstand_menu.gd")
const DeskPage = preload("res://scripts/desk_page.gd")
const Condition = preload("res://scripts/player_condition.gd")
const ClapVolume = preload("res://scripts/clap_volume.gd")
const SamuraiGear = preload("res://scripts/samurai_gear.gd")
const CombatEffects = preload("res://scripts/combat_effects.gd")
const VICTORY: PackedScene = preload("res://scenes/VictoryCinematic.tscn")
const CREATOR_URL: String="https://github.com/medissl"
@export var time_scale: float = 10.0
const ROOM: PackedScene = preload("res://assets/models/room.glb")
const LEFT: PackedScene = preload("res://assets/models/hand_left.glb")
const RIGHT: PackedScene = preload("res://assets/models/hand_right.glb")
const FLY: PackedScene = preload("res://assets/models/mosquito.glb")
const HAND_MODEL_SCALE: float = 1.32
const MIN_HAND_SPREAD: float = .006
const PERCH_WORLD: Array[Vector3]=[Vector3(-1.0,1.9,-3.80),Vector3(.10,1.9,-3.69),Vector3(.9,1.9,-3.73),Vector3(-.86,1.48,-1.80),Vector3(1.0,1.7,-3.30),Vector3(-2.05,.95,-.72)]

var brain: MosquitoBrain
var menu: MenuDirector
var camera_attributes: CameraAttributesPractical
var room_environment: Environment
var condition: RefCounted
var scene_transition: CanvasLayer
var desk_page: Node3D
var quality_level: int=0
var fatigue_player: AudioStreamPlayer
var deadline_player: AudioStreamPlayer
var insect_rim: OmniLight3D
var options_return: String = "menu"
var cinematic_quality: bool = false
var camera: Camera3D
var actor_view: SubViewport
var actor_camera: Camera3D
var actor_composite: ShaderMaterial
var hands: Node3D
var left_pivot: Node3D
var right_pivot: Node3D
var hand_contact: RefCounted
var hand_pose: RefCounted
var nightstand: Node3D
var clap_heat: float = 0.0
var insect: Node3D
var insect_key: OmniLight3D
var wings: Array[Node3D] = []
var forelegs: Array[Node3D] = []
var hud: Control
var buzz: AudioStreamPlayer3D
var buzz_alt: AudioStreamPlayer3D
var buzz_streams: Array[AudioStreamWAV] = []
var buzz_mix: float = 0.0
var buzz_switching: bool = false
var buzz_switch_clock: float = 4.0
var clap_player: AudioStreamPlayer
var squish_player: AudioStreamPlayer
var clap_sounds: Array[AudioStream] = []
var aim := Vector2(.5, .93)
var hand_aim := Vector2(.5, .93)
var mouse_speed: float = 0.0
var motion_accumulator: float = 0.0
var clap_age: float = 10.0
var recoil: float = 0.0
var time: float = 0.0
var mode: String = "menu"
var muted: bool = false
var reduced_motion: bool = false
var fly_world := Vector3.ZERO
var fly_previous := Vector3.ZERO
var clap_animation: float = 0.0
var victory_cinematic: CanvasLayer
var trail_timer: float = 0.0
var trail_dodge: int=0
var dodge_trail_active: bool=false
var afterimages: Array[Node3D]=[]
var screenshot_requested: bool = false
var hand_meshes: Array[MeshInstance3D] = []
var skin_materials: Array[ShaderMaterial] = []
var closing_from: float = 0.0
var hand_contact_stop: float = -1.0
var hand_contact_bob: float = 0.0
var finish_material: ShaderMaterial
var pressure: float = 0.0
var pause_blend: float=0.0
var depth: float = 2.15
var clap_volume: Area3D
var samurai: Node3D
var combat_fx: Node3D
var fov_punch: float=0.0
var miss_kick: float=0.0
var hand_bank:=Vector2.ZERO
var previous_hand_aim:=Vector2(.5,.93)
var fatal_pending: bool=false
var hand_velocity:=Vector2.ZERO
var previous_cursor:=Vector2(.5,.93)
var menu_flight_token: String=""
var menu_flight_from_depth: float=3.2
var menu_flight_depth: float=3.2
var quit_after_capture: bool=false

func _ready() -> void:
	scene_transition=get_node("/root/SceneTransition")
	brain = Brain.new()
	condition = Condition.new()
	menu = Menu.new()
	var room: Node3D = ROOM.instantiate() as Node3D
	add_child(room)
	Visuals.surfaces(room)
	var room_details:=RoomDetails.new();room_details.game=self;add_child(room_details)
	room_environment = Visuals.lighting(self)
	Visuals.rain(self)
	camera = Camera3D.new()
	camera.name = "PlayerCamera"
	camera.position = Vector3(0, 1.57, 2.75)
	camera.fov = 58
	camera.near = .05
	camera.far = 40
	add_child(camera)
	var hand_fill:=OmniLight3D.new()
	hand_fill.name="PlayerWindowBounce";hand_fill.position=Vector3(-.6,.7,-.25)
	hand_fill.light_color=Color("d5dce2");hand_fill.light_energy=3.0;hand_fill.omni_range=3
	hand_fill.light_cull_mask=6;hand_fill.layers=6;hand_fill.shadow_enabled=false
	camera.add_child(hand_fill)
	var hand_rim:=OmniLight3D.new();hand_rim.name="HandsMoonRim"
	hand_rim.position=Vector3(.35,.15,-1.35);hand_rim.light_color=Color("9fc9e7")
	hand_rim.light_energy=.5;hand_rim.omni_range=1.5;hand_rim.light_cull_mask=4;hand_rim.layers=6;camera.add_child(hand_rim)
	camera.look_at(Vector3(0, 1.42, -1.8))
	camera.current = true
	camera.cull_mask = 1
	nightstand = Nightstand.new()
	add_child(nightstand)
	desk_page=DeskPage.new();desk_page.game=self;add_child(desk_page)
	nightstand.desk_page=desk_page
	camera_attributes = CameraAttributesPractical.new()
	camera_attributes.dof_blur_far_enabled = RenderingServer.get_current_rendering_method()!="gl_compatibility"
	camera_attributes.dof_blur_far_distance = 2.7
	camera_attributes.dof_blur_far_transition = 1.5
	camera_attributes.dof_blur_amount = .32
	camera.attributes = camera_attributes
	get_viewport().scaling_3d_scale = .85
	if RenderingServer.get_current_rendering_method()!="gl_compatibility": get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	set_quality_level(0)
	hands = Node3D.new()
	hands.name = "MouseControlledHands"
	camera.add_child(hands)
	left_pivot = make_hand(LEFT, "LeftHand")
	right_pivot = make_hand(RIGHT, "RightHand")
	hand_pose = HandPose.new()
	hand_pose.setup(hand_meshes)
	hand_contact = HandContact.new()
	hand_contact.left = hand_contact.make_body(left_pivot,hand_meshes[0],true,HAND_MODEL_SCALE,self)
	hand_contact.right = hand_contact.make_body(right_pivot,hand_meshes[1],false,HAND_MODEL_SCALE,self)
	hand_contact.configure_pairs(self)
	insect = FLY.instantiate() as Node3D
	insect.name = "LegendaryMosquito"
	insect.scale = Vector3.ONE * .60
	add_child(insect)
	for mesh in insect.find_children("*", "GeometryInstance3D", true, false):
		(mesh as GeometryInstance3D).layers = 2
		(mesh as GeometryInstance3D).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	insect_key = OmniLight3D.new()
	insect_key.light_color = Color("e3d9c2")
	insect_key.light_energy = .75
	insect_key.omni_range = 1.6
	insect_key.light_cull_mask = 2
	insect_key.layers = 6
	add_child(insect_key)
	insect_rim=OmniLight3D.new();insect_rim.light_color=Color("9fc9e7")
	insect_rim.light_energy=.45;insect_rim.omni_range=.55
	insect_rim.light_cull_mask=2;insect_rim.layers=6;add_child(insect_rim)
	build_actor_layer()
	for n in insect.find_children("Wing*", "Node3D", true, false):
		if n.name == "WingLeft" or n.name == "WingRight":
			wings.append(n as Node3D)
	for n in insect.find_children("Leg*", "Node3D", true, false):
		if str(n.name).ends_with("0"): forelegs.append(n as Node3D)
	samurai=SamuraiGear.new();insect.add_child(samurai);samurai.hide()
	var floor_body:=StaticBody3D.new();floor_body.name="GearLandingFloor"
	var floor_shape:=CollisionShape3D.new();var floor_box:=BoxShape3D.new()
	floor_box.size=Vector3(8,.05,8);floor_shape.shape=floor_box;floor_body.position=Vector3(0,-.025,0)
	floor_body.add_child(floor_shape);add_child(floor_body)
	clap_volume=ClapVolume.new();clap_volume.camera=camera;add_child(clap_volume)
	brain.contact_test=clap_volume.contains
	combat_fx=CombatEffects.new();combat_fx.camera=camera;combat_fx.insect=insect;add_child(combat_fx)
	build_audio()
	var finish_layer := CanvasLayer.new()
	finish_layer.layer = 3
	add_child(finish_layer)
	var post_copy:=BackBufferCopy.new()
	post_copy.copy_mode=BackBufferCopy.COPY_MODE_VIEWPORT
	finish_layer.add_child(post_copy)
	var finish := ColorRect.new()
	finish.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	finish.mouse_filter = Control.MOUSE_FILTER_IGNORE
	finish_material = ShaderMaterial.new()
	finish_material.shader = load("res://shaders/finish.gdshader")
	finish.material = finish_material
	finish_layer.add_child(finish)
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	hud = Hud.new()
	hud.game = self
	layer.add_child(hud)
	scene_transition.transition_completed.connect(_on_transition_finished)
	scene_transition.hit_stop_finished.connect(_on_combat_resumed)
	get_window().focus_exited.connect(on_focus_lost)
	# Automated evidence capture is opt-in and never changes the ordinary game rules.
	for arg in OS.get_cmdline_user_args():
		if arg == "--capture":
			screenshot_requested = true
		if arg.begins_with("--quality="): set_quality_level(clampi(arg.get_slice("=",1).to_int(),0,2))
		if arg=="--quit-after-capture": quit_after_capture=true
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	print("ROOM_READY renderer=",RenderingServer.get_current_rendering_method()," version=0.3.0")

func make_hand(scene: PackedScene, hand_name: String) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = hand_name
	hands.add_child(pivot)
	var model := scene.instantiate() as Node3D
	model.rotation_degrees.x = 90
	model.scale = Vector3.ONE * HAND_MODEL_SCALE
	# Blender's fused palm is saved with an object origin off-centre; scene space is retained.
	pivot.add_child(model)
	Visuals.surfaces(model, true)
	# Viewmodel hands must not cast giant camera-scale shadows across the room.
	for mesh in model.find_children("*", "GeometryInstance3D", true, false):
		(mesh as GeometryInstance3D).layers = 4
		(mesh as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mesh is MeshInstance3D:
			hand_meshes.append(mesh as MeshInstance3D)
			for surface in range(mesh.mesh.get_surface_count()):
				var m: Material=mesh.get_surface_override_material(surface)
				if m is ShaderMaterial and m.shader.resource_path.ends_with("hand_skin.gdshader"): skin_materials.append(m)
	return pivot

func build_actor_layer() -> void:
	# First-person actors render above the title controls, with the room's DOF behind them.
	actor_view = SubViewport.new()
	actor_view.name = "ForegroundActors"
	actor_view.transparent_bg = true
	actor_view.handle_input_locally = false
	actor_view.size = Vector2i(get_viewport().get_visible_rect().size*([.75,.90,1.0][quality_level] if RenderingServer.get_current_rendering_method()=="gl_compatibility" else 1.0))
	actor_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	actor_view.world_3d = get_viewport().world_3d
	actor_view.msaa_3d = Viewport.MSAA_2X if RenderingServer.get_current_rendering_method()=="gl_compatibility" else Viewport.MSAA_DISABLED
	if RenderingServer.get_current_rendering_method()!="gl_compatibility": actor_view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	actor_view.scaling_3d_scale = 1.0 if RenderingServer.get_current_rendering_method()=="gl_compatibility" else [.55,.82,1.0][quality_level]
	add_child(actor_view)
	actor_camera = Camera3D.new()
	actor_camera.cull_mask = 14
	actor_camera.near = .05
	actor_camera.far = 12
	actor_camera.fov = camera.fov
	var environment: Environment = room_environment.duplicate()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0,0,0,0)
	environment.sky = null
	environment.ssao_enabled = false
	environment.glow_enabled = false
	environment.fog_enabled = false
	environment.volumetric_fog_enabled = false
	actor_camera.environment = environment
	actor_view.add_child(actor_camera)
	actor_camera.current = true
	var foreground := CanvasLayer.new()
	foreground.layer = 2
	add_child(foreground)
	var surface := TextureRect.new()
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.texture = actor_view.get_texture()
	actor_composite = ShaderMaterial.new()
	actor_composite.shader = load("res://shaders/actor_composite.gdshader")
	surface.material = actor_composite
	surface.stretch_mode = TextureRect.STRETCH_SCALE
	foreground.add_child(surface)

func build_audio() -> void:
	buzz = AudioStreamPlayer3D.new()
	buzz.name = "SpatialWingbeat"
	for file in ["wingbeat", "wingbeat_2", "wingbeat_3"]:
		var stream := load("res://assets/audio/%s.wav" % file) as AudioStreamWAV
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = stream.data.size() / 2
		buzz_streams.append(stream)
	buzz.stream = buzz_streams[0]
	buzz.unit_size = 2.2
	buzz.max_distance = 14
	buzz.volume_db = -18
	buzz.panning_strength = 1.8
	buzz.attenuation_filter_cutoff_hz = 9500
	add_child(buzz)
	buzz.play()
	buzz_alt = AudioStreamPlayer3D.new()
	buzz_alt.unit_size = 2.2
	buzz_alt.max_distance = 14
	buzz_alt.volume_db = -60
	buzz_alt.panning_strength = 1.8
	buzz_alt.stream = buzz_streams[1]
	add_child(buzz_alt)
	clap_player = AudioStreamPlayer.new()
	clap_player.process_mode=Node.PROCESS_MODE_ALWAYS
	clap_player.max_polyphony = 5
	clap_player.volume_db = -6
	add_child(clap_player)
	for i in range(1, 5):
		clap_sounds.append(load("res://assets/audio/clap_%d.wav" % i) as AudioStream)
	squish_player = AudioStreamPlayer.new()
	squish_player.process_mode=Node.PROCESS_MODE_ALWAYS
	squish_player.stream = load("res://assets/audio/squish.wav")
	squish_player.volume_db = -7
	add_child(squish_player)
	fatigue_player=AudioStreamPlayer.new();fatigue_player.stream=preload("res://assets/audio/fatigue_air.wav");fatigue_player.volume_db=-12;add_child(fatigue_player)
	deadline_player=AudioStreamPlayer.new();deadline_player.stream=preload("res://assets/audio/deadline_alarm.wav");deadline_player.volume_db=-10;add_child(deadline_player)

func start_game() -> void:
	request_scene("start")

func _start_round() -> void:
	clear_victory()
	brain = Brain.new()
	brain.contact_test=clap_volume.contains
	samurai.reset();samurai.show();fatal_pending=false
	condition=Condition.new();clap_heat=0
	menu.configure_page("");menu.stage=MenuDirector.Stage.IDLE
	mode = "playing"
	clap_age = 10
	mouse_speed = 0
	motion_accumulator = 0
	hud.help_open = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	var pointer: Vector2 = get_viewport().get_mouse_position() / get_viewport().get_visible_rect().size
	aim = pointer.clamp(Vector2(.05, .10), Vector2(.95, .89))
	hand_aim = aim
	insect.visible = true
	if not buzz.playing:
		buzz.play()
	buzz.stream_paused = false
	buzz_alt.stream_paused = false

func pause_game() -> void:
	if mode != "playing":
		return
	mode = "paused"
	brain.release()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	buzz.stream_paused = true
	buzz_alt.stream_paused = true

func resume_game() -> void:
	mode = "playing"
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	buzz.stream_paused = false
	buzz_alt.stream_paused = false
	mouse_speed = 0
	motion_accumulator = 0

func on_focus_lost() -> void:
	pause_game()

func toggle_sound() -> void:
	muted = not muted
	AudioServer.set_bus_mute(0, muted)
	hud.mute_button.text = "SOUND: OFF" if muted else "SOUND: ON"

func set_quality(high: bool) -> void:
	set_quality_level(2 if high else 1)

func set_quality_level(value: int) -> void:
	quality_level=clampi(value,0,2)
	cinematic_quality=quality_level==2
	get_viewport().scaling_3d_scale = [.65,.85,1.0][quality_level] if RenderingServer.get_current_rendering_method()=="gl_compatibility" else [.50,.82,1.0][quality_level]
	get_viewport().msaa_3d=Viewport.MSAA_2X if RenderingServer.get_current_rendering_method()=="gl_compatibility" else Viewport.MSAA_DISABLED
	if actor_view != null:
		actor_view.scaling_3d_scale = 1.0 if RenderingServer.get_current_rendering_method()=="gl_compatibility" else [.55,.82,1.0][quality_level]
	get_viewport().positional_shadow_atlas_size = [512,1024,2048][quality_level]
	if room_environment!=null:
		var full: bool=RenderingServer.get_current_rendering_method()=="forward_plus" and quality_level>0
		room_environment.ssao_enabled=full;room_environment.volumetric_fog_enabled=full
		room_environment.glow_enabled=quality_level>0 and RenderingServer.get_current_rendering_method()!="gl_compatibility"
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_MEDIUM if cinematic_quality else RenderingServer.ENV_SSAO_QUALITY_LOW, true, .5, 2, 30, 100)
	RenderingServer.camera_attributes_set_dof_blur_quality(RenderingServer.DOF_BLUR_QUALITY_LOW, true)

func show_title() -> void:
	request_scene("title")

func _enter_title() -> void:
	clear_victory()
	mode = "menu"
	options_return="menu"
	brain = Brain.new()
	brain.contact_test=clap_volume.contains;samurai.hide()
	menu.reset()
	clap_age = 10
	buzz.stream_paused = false
	buzz_alt.stream_paused = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

func open_options(return_mode: String = "paused") -> void:
	options_return = return_mode
	mode = "options"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func close_options() -> void:
	if options_return == "paused": mode = "paused"
	else: request_scene("back",menu.hit_position)

func desk_menu_active() -> bool:
	return mode=="menu" or mode=="creator" or (mode=="options" and options_return=="menu")

func request_scene(action: String, origin_uv: Vector2=Vector2(-1,-1)) -> void:
	scene_transition.reduced_motion=reduced_motion
	scene_transition.impact_freeze=not desk_menu_active()
	var point: Vector2=origin_uv*get_viewport().get_visible_rect().size if origin_uv.x>=0 else Vector2(-1,-1)
	scene_transition.change_action(apply_menu_action.bind(action),point)

func exit_game() -> void: request_scene("exit")

func _on_transition_finished() -> void:
	brain.release()
	if desk_menu_active():
		menu.resume_tour()
		aim=Vector2(.5,.94);hand_aim=aim
	else: menu.stage=MenuDirector.Stage.IDLE

func perform_setting(action: String) -> void:
	match action:
		"sound": toggle_sound()
		"graphics": set_quality_level((quality_level+1)%3)
		"motion": reduced_motion=not reduced_motion
		"github":
			brain.release()
			open_creator_link()
		"back": close_options()

func open_creator_link() -> void:
	var result: Error=OS.shell_open(CREATOR_URL)
	if result!=OK: push_warning("Could not open the creator's GitHub: "+error_string(result))

func apply_menu_action(action: String) -> void:
	match action:
		"start": _start_round()
		"title","back": _enter_title()
		"options","creator":
			mode=action;options_return="menu";menu.configure_page(action)
			Input.mouse_mode=Input.MOUSE_MODE_HIDDEN
		"exhausted":
			mode=action;menu.configure_page("");menu.stage=MenuDirector.Stage.IDLE
			brain.release();Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
			if action=="exhausted": deadline_player.play()
		"exit": get_tree().quit()

func _unhandled_input(event: InputEvent) -> void:
	if mode=="cinematic": return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		brain.release();return
	if scene_transition.busy or menu.is_busy(): return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ENTER,KEY_TAB: return
			KEY_ESCAPE:
				if mode == "playing": pause_game()
				elif mode == "paused": resume_game()
				elif mode == "options" and options_return=="paused": close_options()
			KEY_R:
				if mode=="exhausted": start_game()
			KEY_M:
				toggle_sound()
			KEY_H:
				if mode == "paused": hud.help_open = not hud.help_open
			KEY_F:
				get_window().mode = Window.MODE_WINDOWED if get_window().mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
			KEY_F8:
				reduced_motion = not reduced_motion
	if mode=="options" and options_return=="paused" and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var action: String=desk_page.mouse_action(camera,event.position/get_viewport().get_visible_rect().size,get_viewport().get_visible_rect().size)
		if not action.is_empty(): perform_setting(action)
		return
	if mode != "playing" and not desk_menu_active():
		return
	if event is InputEventMouseMotion or (event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed):
		var viewport_size: Vector2 = get_viewport().get_visible_rect().size
		aim = (event.position / viewport_size).clamp(Vector2(.035, .035), Vector2(.965, .965))
		if event is InputEventMouseMotion: motion_accumulator += event.relative.length() / viewport_size.y
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if menu.is_busy(): return
		if event.pressed:
			# Commit the clap at this click's cursor position; idle follow lag must not
			# leave the visible palm and the contact test trailing behind a quick click.
			hand_aim=aim
			if mode=="playing": pause_blend=0
			if mode == "playing": clap()
			elif not brain.held:
				closing_from = clap_animation
				clap_age = 0
				brain.held = true
				menu.request_swat()
		else:
			brain.release()

func clap() -> void:
	if brain.held or brain.stun_remaining>0 or not condition.try_clap(): return
	if brain.press(hand_aim, mouse_speed) == "swing":
		clap_heat=condition.heat
		closing_from = clap_animation
		clap_age = 0
		combat_fx.reduced_motion=reduced_motion
		combat_fx.clap(camera.project_position(hand_aim*get_viewport().get_visible_rect().size,1.12))
		if brain.event=="dodge": combat_fx.parry(insect.global_position)
		elif brain.event=="parry": contact_feedback("parry")

func contact_feedback(result: String) -> void:
	if result=="miss":
		condition.miss();miss_kick=.015 if not reduced_motion else 0
	if result in ["miss","armor","dead"]:
		hud.spawn_sweat()
		play_clap()
		pressure = .65 if not reduced_motion else 0
	if result in ["armor","dead"]:
		recoil=.018 if not reduced_motion else 0
		fov_punch=3.5 if not reduced_motion else 0
		combat_fx.impact("CLANG!" if result=="armor" else "SMACK!",hand_aim*get_viewport().get_visible_rect().size,brain.broken_piece if result=="armor" else -1)
		if result=="armor":
			samurai.detach(brain.broken_piece,self)
			if brain.broken_piece<=1: combat_fx.parry(insect.global_position)
		else:
			squish_player.play();fatal_pending=true
		scene_transition.hit_stop(.10)
	elif result=="dodge" and brain.boss_phase()<=2: combat_fx.parry(insect.global_position)
	elif result=="alert":
		combat_fx.impact("!",brain.position*get_viewport().get_visible_rect().size)
	elif result=="parry":
		condition.miss();play_clap();combat_fx.parry(insect.global_position)
		combat_fx.impact("PARRY!",brain.position*get_viewport().get_visible_rect().size)
	elif result=="escape":
		combat_fx.echo(brain.boss_phase())

func _on_combat_resumed() -> void:
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): brain.release()
	if fatal_pending:
		fatal_pending=false;begin_victory()

func begin_victory() -> void:
	if is_instance_valid(victory_cinematic): return
	mode="cinematic";brain.release()
	hands.hide();insect.hide();hud.mode=mode
	get_viewport().disable_3d=true;actor_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	buzz.stream_paused=true;buzz_alt.stream_paused=true
	victory_cinematic=VICTORY.instantiate()
	victory_cinematic.stats={"clock":condition.clock_text(),"claps":brain.claps}
	victory_cinematic.reduced_motion=reduced_motion
	victory_cinematic.source_camera=camera.global_transform
	victory_cinematic.hit_position=camera.project_position(hand_aim*get_viewport().get_visible_rect().size,depth)
	victory_cinematic.replay_requested.connect(start_game)
	victory_cinematic.menu_requested.connect(show_title)
	add_child(victory_cinematic)

func clear_victory() -> void:
	get_viewport().disable_3d=false
	if actor_view!=null: actor_view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	if is_instance_valid(combat_fx): combat_fx.reset()
	afterimages.clear();trail_dodge=0;dodge_trail_active=false
	if is_instance_valid(victory_cinematic):
		victory_cinematic.queue_free();victory_cinematic=null
	Engine.time_scale=1.0

func play_clap() -> void:
	clap_player.stream = clap_sounds[randi_range(0,clap_sounds.size()-1)]
	clap_player.pitch_scale = randf_range(.97,1.04)
	clap_player.play()

func _process(delta: float) -> void:
	if mode=="cinematic": return
	time += delta
	# Every projection in this frame must use the same camera, including impact motion.
	if mode=="playing" and not reduced_motion:
		camera.h_offset=sin(time*41)*recoil
		camera.v_offset=cos(time*35)*recoil*.4-miss_kick
	else:
		camera.h_offset=0;camera.v_offset=0
	if mode=="playing":
		fov_punch=move_toward(fov_punch,0,delta*(3.5/.12));camera.fov=58-fov_punch
	else: fov_punch=0;recoil=0;miss_kick=0
	miss_kick=move_toward(miss_kick,0,delta*.10)
	var size: Vector2=get_viewport().get_visible_rect().size
	var table_view: bool=desk_menu_active()
	var focus_page: String=mode if mode in ["options","creator"] else "menu"
	if table_view and menu.stage==MenuDirector.Stage.SWAT and menu.clock>.12:
		if menu.selected in ["options","creator"]: focus_page=menu.selected
		elif menu.selected=="back": focus_page="menu"
	nightstand.set_view(camera,table_view,focus_page,delta)
	for light in get_tree().get_nodes_in_group("BedroomPrimaryLights"):
		if is_ancestor_of(light): light.visible=not table_view
	var paused_options: bool=mode=="options" and options_return=="paused"
	pause_blend=move_toward(pause_blend,1.0 if mode=="paused" or paused_options else 0.0,delta*5)
	desk_page.configure(mode if mode in ["options","creator"] else "",paused_options,camera,nightstand.position)
	nightstand.update_layout(camera,size)
	desk_page.update_layout(camera,size)
	if paused_options: desk_page.hover_action=desk_page.mouse_action(camera,get_viewport().get_mouse_position()/size,size)
	hands.scale=Vector3.ONE*(.44 if table_view and mode!="menu" else (.70 if table_view else 1.0))
	update_hand_aim(delta)
	combat_fx.reduced_motion=reduced_motion
	if table_view:
		menu.step(delta,hand_aim,get_viewport().get_visible_rect().size)
		if menu.event=="miss": play_clap()
		if menu.event == "hit":
			recoil=0;pressure=0
			if menu.selected in MenuDirector.INLINE: play_clap();perform_setting(menu.selected)
			else: request_scene(menu.selected,menu.hit_position)
	var active: bool = mode == "playing"
	if active:
		for i in range(PERCH_WORLD.size()): brain.perch_targets[i]=camera.unproject_position(PERCH_WORLD[i])/size
		condition.step(delta,time_scale)
		clap_heat=condition.heat
		var measured_speed: float = motion_accumulator / maxf(delta, .001)
		mouse_speed = lerpf(mouse_speed, measured_speed, 1.0 - exp(-delta * 14.0))
		motion_accumulator = 0.0
		hand_velocity=(hand_aim-previous_cursor)*Vector2(size.x/size.y,1)/maxf(delta,.001);previous_cursor=hand_aim
		brain.step(delta, hand_aim, mouse_speed)
		clap_volume.update_volume(hand_aim,brain.position,depth,brain.active_remaining>0)
		if not brain.event.is_empty(): contact_feedback(brain.event)
		if mode=="cinematic": return
		if condition.fatigue_event: fatigue_player.play();condition.fatigue_event=false
		if condition.deadline_reached() and brain.phase not in [MosquitoBrain.Phase.CAUGHT,MosquitoBrain.Phase.DEAD] and not scene_transition.busy: request_scene("exhausted")
	elif table_view:
		brain.position = menu.position
		brain.phase = MosquitoBrain.Phase.TAUNT if menu.landed else MosquitoBrain.Phase.ROAM
	hands.visible=not (mode=="exhausted" or paused_options or (mode=="paused" and pause_blend>=.98))
	if hands.visible:
		animate_insect(delta)
		animate_hands(delta)
	else: insect.visible=false
	insect_rim.global_position=insect.global_position+camera.global_basis*Vector3(-.12,.15,-.04)
	var wetness: float=smoothstep(.65,1.0,condition.heat) if active and not reduced_motion else 0.0
	for m in skin_materials: m.set_shader_parameter("sweat",wetness)
	update_audio(delta)
	pressure = maxf(0, pressure-delta*9)
	finish_material.set_shader_parameter("pressure", pressure)
	finish_material.set_shader_parameter("grain_time",time if not reduced_motion else 0.0)
	var ear: float=clampf((1.95-depth)/.45,0,1) if active and not reduced_motion else 0.0
	finish_material.set_shader_parameter("ear_strength",ear)
	finish_material.set_shader_parameter("ear_side",brain.position.x)
	finish_material.set_shader_parameter("contact_point", hand_aim)
	finish_material.set_shader_parameter("background_blur",pause_blend*.8)
	finish_material.set_shader_parameter("vignette",.14+pause_blend*.32)
	finish_material.set_shader_parameter("fatigue",condition.sleepiness()*.5 if active and not reduced_motion else 0.0)
	camera_attributes.dof_blur_amount=lerpf(camera_attributes.dof_blur_amount,.20 if mode=="paused" or paused_options else (.10 if table_view else 0.0),1-exp(-delta*7))
	camera_attributes.dof_blur_far_enabled=(mode=="paused" or paused_options or table_view) and RenderingServer.get_current_rendering_method()!="gl_compatibility"
	camera_attributes.dof_blur_far_distance=5.2 if table_view else 2.7
	actor_view.size = Vector2i(get_viewport().get_visible_rect().size*([.75,.90,1.0][quality_level] if RenderingServer.get_current_rendering_method()=="gl_compatibility" else 1.0))
	actor_camera.global_transform = camera.global_transform
	actor_camera.fov = camera.fov
	actor_camera.h_offset = camera.h_offset
	actor_camera.v_offset = camera.v_offset
	hud.mode = mode
	hud.aim = aim
	hud.fly = brain.position
	nightstand.update_scene(menu,reduced_motion,aim,size,delta)
	if screenshot_requested and time > 2.0:
		screenshot_requested = false
		capture_evidence()

func animate_insect(delta: float) -> void:
	var screen_size: Vector2 = get_viewport().get_visible_rect().size
	if desk_menu_active() and menu.stage==MenuDirector.Stage.TOUR:
		samurai.hide()
		var scale_value: float=.12 if mode=="creator" else (.14 if mode=="options" else .40)
		insect.scale=insect.scale.lerp(Vector3.ONE*scale_value,1-exp(-delta*10))
		var token: String=menu.page+":"+str(menu.route_index)
		if token!=menu_flight_token:
			menu_flight_token=token;menu_flight_from_depth=clampf(-camera.to_local(insect.global_position).z,.45,6)
		var entry: String=menu.route[menu.route_index]
		var target_depth: float=-camera.to_local(nightstand.target_point(entry)).z if entry in menu.targets else 3.2
		var t: float=smoothstep(0,.70,menu.route_clock)
		menu_flight_depth=lerpf(menu_flight_from_depth,target_depth,t)-sin(t*PI)*.10
		var before: Vector3=insect.global_position
		insect.global_position=camera.project_position(menu.position*screen_size,menu_flight_depth)
		var velocity: Vector3=insect.global_position-before
		if velocity.length()>.001:
			insect.rotation.y=lerp_angle(insect.rotation.y,atan2(-velocity.x,-velocity.z),1-exp(-delta*12))
		insect.rotation.z=lerpf(insect.rotation.z,clampf(velocity.x*-4,-.3,.3) if not menu.landed else 0,1-exp(-delta*10))
		insect_key.position = insect.position+Vector3(.1,.25,.1)
		for i in range(wings.size()): wings[i].rotation.z = sin(time*(22 if menu.landed else 85))*.62*(-1 if i==0 else 1)
		insect.visible = true
		return
	if menu.stage == MenuDirector.Stage.SWAT:
		if menu.selected in MenuDirector.INLINE:
			insect.visible=true
			insect.global_position=camera.project_position(menu.position*screen_size,menu_flight_depth)
			for i in range(wings.size()): wings[i].rotation.z=sin(time*85)*.62*(-1 if i==0 else 1)
			insect_key.position=insect.position+Vector3(.1,.25,.1)
			return
		var fall: float = clampf((menu.clock-.31)/.75,0,1)
		insect.visible = menu.clock > .31 and fall < 1.0
		insect.scale = Vector3.ONE*.34
		insect.position = camera.project_position((menu.hit_position+Vector2(.018*sin(fall*3),.85*fall*fall))*screen_size,1.15+.15*fall)
		insect.rotation = Vector3(fall*5.1,fall*3.6,fall*7.2)
		insect_key.position = insect.position+camera.global_basis*Vector3(.1,.2,.4)
		return
	if mode != "playing" and not desk_menu_active():
		insect.visible = false
		return
	insect.scale = Vector3.ONE*.4875
	samurai.show();samurai.update_state(delta,brain.hp,brain.phase in [MosquitoBrain.Phase.TELEGRAPH,MosquitoBrain.Phase.PERCHED])
	var desired_depth: float = 2.10 + .55 * sin(time * .8)
	if brain.phase == MosquitoBrain.Phase.TAUNT or brain.phase == MosquitoBrain.Phase.TELEGRAPH or brain.phase == MosquitoBrain.Phase.OPENING:
		desired_depth = 2.10
	elif brain.phase==MosquitoBrain.Phase.PERCHED: desired_depth=-camera.to_local(PERCH_WORLD[brain.perch_index]).z
	elif brain.phase==MosquitoBrain.Phase.PANIC: desired_depth=3.2
	elif brain.stun_remaining>0: desired_depth=1.35
	depth = lerpf(depth, desired_depth, 1-exp(-delta*4))
	fly_previous = fly_world
	fly_world = camera.project_position(brain.position * screen_size, depth)
	insect.position = fly_world
	insect_key.position = fly_world + camera.global_basis * Vector3(.15,.25,.45)
	insect_key.light_color=Color("f8a08b") if brain.hp==1 else Color("e3d9c2")
	var velocity: Vector3 = fly_world - fly_previous
	if velocity.length() > .002:
		insect.rotation.y = lerp_angle(insect.rotation.y, atan2(-velocity.x, -velocity.z), 1.0 - exp(-delta * 5))
	insect.rotation.z = sin(time * 5.2) * .16
	insect.rotation.x = sin(time * 3.0) * .08
	var wing_speed: float = 85.0
	if brain.phase == MosquitoBrain.Phase.TAUNT:
		insect.rotation.y = lerp_angle(insect.rotation.y, PI + sin(time*2.0)*.15, 1-exp(-delta*5))
	elif brain.phase == MosquitoBrain.Phase.TELEGRAPH:
		wing_speed = 24.0
		insect.rotation.x = -.15 - sin(brain.phase_time * PI / brain.stretch_duration) * .52
		insect.rotation.y = lerp_angle(insect.rotation.y, PI if brain.feint else PI*.5, 1-exp(-delta*6))
	elif brain.phase == MosquitoBrain.Phase.OPENING:
		wing_speed = 12.0
		insect.rotation.x = -.08
	elif brain.phase==MosquitoBrain.Phase.PERCHED:
		wing_speed=8;insect.rotation.x=-PI/2;insect.rotation.z=0
	elif brain.phase == MosquitoBrain.Phase.DODGE:
		insect.rotation.z = clampf(velocity.x * -30, -.8, .8)
		insect.rotation.x = -.32
	for i in range(wings.size()):
		wings[i].rotation.z = sin(time * wing_speed) * .62 * (-1.0 if i == 0 else 1.0)
		wings[i].rotation.x = .12
		wings[i].scale.y=1.0+sin(time*wing_speed*1.4)*.08
	for i in range(forelegs.size()):
		var grooming: float = .26 + sin(time*13)*.17 if brain.phase == MosquitoBrain.Phase.TAUNT else 0.0
		forelegs[i].rotation.z = lerpf(forelegs[i].rotation.z, grooming*(-1 if i == 0 else 1), 1-exp(-delta*12))
	insect.visible = brain.phase != MosquitoBrain.Phase.CAUGHT and brain.phase != MosquitoBrain.Phase.DEAD
	# Reuse three mesh silhouettes, never duplicate actor scripts or physics nodes.
	trail_timer -= delta
	if brain.boss_phase()>=2 and brain.phase in [MosquitoBrain.Phase.DODGE,MosquitoBrain.Phase.ROAM,MosquitoBrain.Phase.PANIC] and velocity.length()>.01 and trail_timer<=0 and not reduced_motion:
		trail_timer = .06
		make_afterimage()
	if brain.hp==1 and int(time*3)!=int((time-delta)*3) and not reduced_motion:
		combat_fx.steam.global_position=insect.global_position;combat_fx.steam.restart();combat_fx.steam.emitting=true

func make_afterimage() -> void:
	combat_fx.reduced_motion=reduced_motion
	var ghost: Node3D=combat_fx.echo(brain.boss_phase())
	if ghost!=null and ghost not in afterimages: afterimages.append(ghost)

func update_hand_aim(delta: float) -> void:
	var target_aim: Vector2 = aim if mode in ["playing","paused"] or desk_menu_active() else Vector2(.76,.87)
	if menu.stage == MenuDirector.Stage.SWAT: target_aim = menu.hit_position
	hand_aim = hand_aim.lerp(target_aim, 1.0 - exp(-delta * 35))

func animate_hands(delta: float) -> void:
	clap_age += delta
	var s: Vector2 = get_viewport().get_visible_rect().size
	var view_depth: float=.72 if desk_menu_active() and mode!="menu" else 1.12
	var pulse: float=.025*sin(clampf(clap_age/.16,0,1)*PI)
	var p: Vector3 = camera.to_local(camera.project_position(hand_aim * s, view_depth+pulse))
	var cursor_velocity: Vector2=(hand_aim-previous_hand_aim)/maxf(delta,.001)
	previous_hand_aim=hand_aim
	var target_bank:=Vector2(clampf(cursor_velocity.y*.018,-.04,.04),clampf(-cursor_velocity.x*.025,-.07,.07)) if not reduced_motion else Vector2.ZERO
	hand_bank=hand_bank.lerp(target_bank,1-exp(-delta*12))
	hands.rotation=Vector3(hand_bank.x,0,hand_bank.y+sin(time*1.6)*.002*(1-clap_animation))
	# Aim with the visible palm center, not the wrist origin 39px below it.
	# Move along the aim ray during closure so recoil cannot shift the contact point.
	hands.position = p-hands.basis*(Vector3(0,.030,0)*HAND_MODEL_SCALE)
	hands.position.y -= menu.hand_lower*.85
	hands.position.y -= pause_blend*.70
	var close: float = 0.0
	if clap_age < .065:
		close = lerpf(closing_from, 1.0, ease(clap_age/.065, .4))
	elif brain.held or (mode=="playing" and brain.attack_active()):
		close = 1.0
	else:
		close = move_toward(clap_animation, 0, delta*6.5)
	if menu.stage == MenuDirector.Stage.SWAT:
		close = 1.0-smoothstep(.26,.62,menu.clock)
	if mode=="playing" and brain.stun_remaining>0: close=0
	clap_animation = close
	var spread: float = lerpf(.215, MIN_HAND_SPREAD, close)
	if mode=="playing": spread+=.12*smoothstep(0,.6,brain.stun_remaining)
	var bob: float = sin(time * 1.6) * .004*(1.0-close) if not reduced_motion else 0.0
	left_pivot.position = Vector3(-spread, bob, 0)
	right_pivot.position = Vector3(spread, -bob, 0)
	# Rotate intact hands so the thumbs face the player as the palms approach.
	left_pivot.rotation = Vector3(lerpf(.04,0,close), lerpf(-.62, -PI / 2, close), lerpf(-.17, 0, close))
	right_pivot.rotation = Vector3(lerpf(.04,0,close), lerpf(.62, PI / 2, close), lerpf(.17, 0, close))
	hand_contact.resolve_spread(hands,left_pivot,right_pivot,spread)
	hand_pose.apply_contacts(hand_contact.resolve_digits(left_pivot,right_pivot,close))
	hand_contact_stop = close if hand_contact.last_blocked else -1.0
	recoil = maxf(0.0, recoil - delta * .26)
	update_wrist_fade()

func update_wrist_fade() -> void:
	if actor_composite == null: return
	var size: Vector2 = get_viewport().get_visible_rect().size
	var widths := Vector2.ZERO
	for i in range(2):
		var pivot: Node3D = left_pivot if i==0 else right_pivot
		var top: Vector2 = camera.unproject_position(pivot.to_global(Vector3(0,-.074,0)*HAND_MODEL_SCALE))/size
		var bottom: Vector2 = camera.unproject_position(pivot.to_global(Vector3(0,-.125,0)*HAND_MODEL_SCALE))/size
		var center: Vector2 = camera.unproject_position(pivot.to_global(Vector3(0,-.100,0)*HAND_MODEL_SCALE))/size
		var width: float = .001
		for x in [-.038,.038]:
			for z in [-.025,.025]:
				var edge: Vector2 = camera.unproject_position(pivot.to_global(Vector3(x,-.100,z)*HAND_MODEL_SCALE))/size
				width = maxf(width,edge.distance_to(center)*1.25)
		widths[i] = width
		actor_composite.set_shader_parameter("left_wrist" if i==0 else "right_wrist",Vector4(top.x,top.y,bottom.x,bottom.y))
	actor_composite.set_shader_parameter("wrist_width",widths)

func update_audio(delta: float) -> void:
	var relative: Vector3 = camera.to_local(fly_world)
	relative.x *= 1.45
	relative.z *= .65
	buzz.global_position = camera.to_global(relative)
	buzz_alt.global_position = buzz.global_position
	if mode != "paused":
		buzz_switch_clock -= delta
		if buzz_switch_clock < 0 and not buzz_switching:
			buzz_alt.stream = buzz_streams[randi_range(0,buzz_streams.size()-1)]
			buzz_alt.play()
			buzz_switching = true
		if buzz_switching:
			buzz_mix = move_toward(buzz_mix,1,delta*2.2)
			if buzz_mix >= .999:
				var previous: AudioStreamPlayer3D = buzz
				buzz = buzz_alt
				buzz_alt = previous
				buzz_alt.stop()
				buzz_mix = 0
				buzz_switching = false
				buzz_switch_clock = randf_range(3.2,6.5)
	var silent: bool = brain.phase in [MosquitoBrain.Phase.CAUGHT,MosquitoBrain.Phase.DEAD] or menu.is_busy() or not (mode=="playing" or desk_menu_active())
	var desired: float = -70 if silent else (-23.0 if desk_menu_active() else -12.0)
	if mode=="playing" and brain.phase==MosquitoBrain.Phase.PERCHED: desired=-23
	if brain.phase == MosquitoBrain.Phase.TELEGRAPH:
		desired -= 4.0 * sin(brain.phase_time*PI/brain.stretch_duration)
	buzz.volume_db = desired + linear_to_db(maxf(.001,1-buzz_mix))
	buzz_alt.volume_db = desired + linear_to_db(maxf(.001,buzz_mix))
	var pitch: float = 1.0 + sin(time*3.1)*.018 + sin(time*7.73)*.009
	if mode=="playing" and brain.phase==MosquitoBrain.Phase.TELEGRAPH: pitch+=.17*clampf(brain.phase_time/.3,0,1)
	if mode=="playing" and brain.hp<=2: pitch+=.06
	if brain.phase == MosquitoBrain.Phase.DODGE: pitch += .06
	buzz.pitch_scale = lerpf(buzz.pitch_scale,pitch,1-exp(-delta*10))
	buzz_alt.pitch_scale = buzz.pitch_scale*.992

func capture_evidence() -> void:
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://diagnostics"))
	var result: Error=image.save_png("user://diagnostics/startup.png")
	print("CAPTURED startup ",ProjectSettings.globalize_path("user://diagnostics/startup.png")," result=",result)
	if quit_after_capture: get_tree().quit(0 if result==OK else 1)

func _exit_tree() -> void:
	# Explicitly release active playbacks before the audio thread shuts down.
	for player in [buzz,buzz_alt,clap_player,squish_player]:
		if not is_instance_valid(player): continue
		if player is AudioStreamPlayer:
			(player as AudioStreamPlayer).stop()
			(player as AudioStreamPlayer).stream = null
		elif player is AudioStreamPlayer3D:
			(player as AudioStreamPlayer3D).stop()
			(player as AudioStreamPlayer3D).stream = null
	buzz_streams.clear()
	clap_sounds.clear()
