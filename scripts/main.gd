extends Node3D

const Brain = preload("res://scripts/mosquito_brain.gd")
const Hud = preload("res://scripts/hud.gd")
const Visuals = preload("res://scripts/room_visuals.gd")
const Menu = preload("res://scripts/menu_director.gd")
const HandContact = preload("res://scripts/hand_contact.gd")
const HandPose = preload("res://scripts/hand_pose.gd")
const Nightstand = preload("res://scripts/nightstand_menu.gd")
const DeskPage = preload("res://scripts/desk_page.gd")
const Condition = preload("res://scripts/player_condition.gd")
const VICTORY: PackedScene = preload("res://scenes/VictoryCinematic.tscn")
const CREATOR_URL: String="https://github.com/medissl"
@export var time_scale: float = 10.0
const ROOM: PackedScene = preload("res://assets/models/room.glb")
const LEFT: PackedScene = preload("res://assets/models/hand_left.glb")
const RIGHT: PackedScene = preload("res://assets/models/hand_right.glb")
const FLY: PackedScene = preload("res://assets/models/mosquito.glb")
const HAND_MODEL_SCALE: float = 1.32
const MIN_HAND_SPREAD: float = .006

var brain: MosquitoBrain
var menu: MenuDirector
var camera_attributes: CameraAttributesPractical
var room_environment: Environment
var condition: RefCounted
var scene_transition: CanvasLayer
var desk_page: Node3D
var quality_level: int=1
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
var depth: float = 2.15

func _ready() -> void:
	scene_transition=get_node("/root/SceneTransition")
	brain = Brain.new()
	condition = Condition.new()
	menu = Menu.new()
	var room: Node3D = ROOM.instantiate() as Node3D
	add_child(room)
	Visuals.surfaces(room)
	room_environment = Visuals.lighting(self)
	Visuals.rain(self)
	camera = Camera3D.new()
	camera.name = "PlayerCamera"
	camera.position = Vector3(0, 1.57, 2.75)
	camera.fov = 58
	camera.near = .05
	camera.far = 40
	add_child(camera)
	camera.look_at(Vector3(0, 1.42, -1.8))
	camera.current = true
	camera.cull_mask = 1
	nightstand = Nightstand.new()
	add_child(nightstand)
	desk_page=DeskPage.new();desk_page.game=self;add_child(desk_page)
	nightstand.desk_page=desk_page
	camera_attributes = CameraAttributesPractical.new()
	camera_attributes.dof_blur_far_enabled = true
	camera_attributes.dof_blur_far_distance = 2.7
	camera_attributes.dof_blur_far_transition = 1.5
	camera_attributes.dof_blur_amount = .32
	camera.attributes = camera_attributes
	get_viewport().scaling_3d_scale = .85
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	set_quality(false)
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
	build_audio()
	var finish_layer := CanvasLayer.new()
	finish_layer.layer = 1
	add_child(finish_layer)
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
	get_window().focus_exited.connect(on_focus_lost)
	# Automated evidence capture is opt-in and never changes the ordinary game rules.
	for arg in OS.get_cmdline_user_args():
		if arg == "--capture":
			screenshot_requested = true
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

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
	actor_view.size = Vector2i(get_viewport().get_visible_rect().size)
	actor_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	actor_view.world_3d = get_viewport().world_3d
	actor_view.msaa_3d = Viewport.MSAA_DISABLED
	actor_view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	actor_view.scaling_3d_scale = 1.0 if cinematic_quality else .82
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
	actor_camera.environment = environment
	actor_view.add_child(actor_camera)
	actor_camera.current = true
	var foreground := CanvasLayer.new()
	foreground.layer = 3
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
	clap_player.max_polyphony = 5
	clap_player.volume_db = -6
	add_child(clap_player)
	for i in range(1, 5):
		clap_sounds.append(load("res://assets/audio/clap_%d.wav" % i) as AudioStream)
	squish_player = AudioStreamPlayer.new()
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
	hud.mute_button.text = "SOUND OFF" if muted else "SOUND ON"

func set_quality(high: bool) -> void:
	set_quality_level(2 if high else 1)

func set_quality_level(value: int) -> void:
	quality_level=clampi(value,0,2)
	cinematic_quality=quality_level==2
	get_viewport().scaling_3d_scale = [.65,.82,1.0][quality_level]
	if actor_view != null: actor_view.scaling_3d_scale = [.65,.82,1.0][quality_level]
	get_viewport().positional_shadow_atlas_size = [512,1024,2048][quality_level]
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
			if mode == "playing": clap()
			elif not brain.held:
				closing_from = clap_animation
				clap_age = 0
				brain.held = true
				menu.request_swat()
		else:
			brain.release()

func clap() -> void:
	if brain.held or not condition.try_clap(): return
	if brain.press(hand_aim, mouse_speed) == "swing":
		clap_heat=condition.heat
		closing_from = clap_animation
		clap_age = 0

func contact_feedback(result: String) -> void:
	if result=="miss": condition.miss()
	if result == "miss" or result == "caught" or result == "crush" or result == "dead":
		hud.spawn_sweat()
		play_clap()
		pressure = .65 if not reduced_motion else 0
	if result == "caught" or result == "crush" or result == "dead":
		recoil = .012 if result != "dead" else .030
		if result == "dead":
			squish_player.play()
			begin_victory()

func begin_victory() -> void:
	if is_instance_valid(victory_cinematic): return
	mode="cinematic";brain.release()
	hands.hide();insect.hide();hud.mode=mode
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
	for ghost in afterimages:
		if is_instance_valid(ghost): ghost.queue_free()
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
	if not reduced_motion:
		camera.h_offset=sin(time*41)*recoil
		camera.v_offset=cos(time*35)*recoil*.4
	else:
		camera.h_offset=0;camera.v_offset=0
	var size: Vector2=get_viewport().get_visible_rect().size
	var table_view: bool=desk_menu_active()
	var focus_page: String=mode if mode in ["options","creator"] else "menu"
	if table_view and menu.stage==MenuDirector.Stage.SWAT and menu.clock>.12:
		if menu.selected in ["options","creator"]: focus_page=menu.selected
		elif menu.selected=="back": focus_page="menu"
	nightstand.set_view(camera,table_view,focus_page,delta)
	var paused_options: bool=mode=="options" and options_return=="paused"
	desk_page.configure(mode if mode in ["options","creator"] else "",paused_options,camera,nightstand.position)
	nightstand.update_layout(camera,size)
	desk_page.update_layout(camera,size)
	if paused_options: desk_page.hover_action=desk_page.mouse_action(camera,get_viewport().get_mouse_position()/size,size)
	hands.scale=Vector3.ONE*(.44 if table_view and mode!="menu" else (.70 if table_view else 1.0))
	update_hand_aim(delta)
	if table_view:
		menu.step(delta,hand_aim,get_viewport().get_visible_rect().size)
		if menu.event=="miss": play_clap()
		if menu.event == "hit":
			recoil = .014 if not reduced_motion else 0
			pressure = .55 if not reduced_motion else 0
			if menu.selected in MenuDirector.INLINE: play_clap();perform_setting(menu.selected)
			else: request_scene(menu.selected,menu.hit_position)
	var active: bool = mode == "playing"
	if active:
		condition.step(delta,time_scale)
		clap_heat=condition.heat
		var measured_speed: float = motion_accumulator / maxf(delta, .001)
		mouse_speed = lerpf(mouse_speed, measured_speed, 1.0 - exp(-delta * 14.0))
		motion_accumulator = 0.0
		brain.step(delta, hand_aim, mouse_speed)
		if not brain.event.is_empty(): contact_feedback(brain.event)
		if mode=="cinematic": return
		if condition.fatigue_event: fatigue_player.play();condition.fatigue_event=false
		if condition.deadline_reached() and brain.phase not in [MosquitoBrain.Phase.CAUGHT,MosquitoBrain.Phase.DEAD] and not scene_transition.busy: request_scene("exhausted")
	elif table_view:
		brain.position = menu.position
		brain.phase = MosquitoBrain.Phase.TAUNT if menu.landed else MosquitoBrain.Phase.ROAM
	hands.visible=not (mode in ["paused","exhausted"] or paused_options)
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
	finish_material.set_shader_parameter("contact_point", hand_aim)
	finish_material.set_shader_parameter("background_blur",.8 if mode=="paused" or paused_options else 0.0)
	finish_material.set_shader_parameter("fatigue",condition.sleepiness()*.5 if active and not reduced_motion else 0.0)
	camera_attributes.dof_blur_amount=lerpf(camera_attributes.dof_blur_amount,.20 if mode=="paused" or paused_options else 0.0,1-exp(-delta*7))
	camera_attributes.dof_blur_far_enabled=mode=="paused" or paused_options
	actor_view.size = Vector2i(get_viewport().get_visible_rect().size)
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
		insect.scale = Vector3.ONE*(.12 if mode=="creator" else (.14 if mode=="options" else .40))
		insect.position = nightstand.target_point(menu.landing_action) if menu.landed else nightstand.hover_world(camera,menu.position,screen_size)
		insect.rotation = Vector3(0,time*.35,sin(time*7)*.05)
		insect_key.position = insect.position+Vector3(.1,.25,.1)
		for i in range(wings.size()): wings[i].rotation.z = sin(time*(22 if menu.landed else 85))*.62*(-1 if i==0 else 1)
		insect.visible = true
		return
	if menu.stage == MenuDirector.Stage.SWAT:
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
	insect.scale = Vector3.ONE*.60
	var desired_depth: float = 2.15 + .45 * sin(time * .8)
	if brain.phase == MosquitoBrain.Phase.TAUNT or brain.phase == MosquitoBrain.Phase.TELEGRAPH or brain.phase == MosquitoBrain.Phase.OPENING:
		desired_depth = 2.10
	depth = lerpf(depth, desired_depth, 1-exp(-delta*4))
	fly_previous = fly_world
	fly_world = camera.project_position(brain.position * screen_size, depth)
	insect.position = fly_world
	insect_key.position = fly_world + camera.global_basis * Vector3(.15,.25,.45)
	var velocity: Vector3 = fly_world - fly_previous
	if velocity.length() > .002:
		insect.rotation.y = lerp_angle(insect.rotation.y, atan2(-velocity.x, -velocity.z), 1.0 - exp(-delta * 5))
	insect.rotation.z = sin(time * 5.2) * .16
	insect.rotation.x = sin(time * 3.0) * .08
	var wing_speed: float = 85.0
	if brain.phase == MosquitoBrain.Phase.TAUNT:
		insect.rotation.y = lerp_angle(insect.rotation.y, PI + sin(time*2.0)*.15, 1-exp(-delta*5))
	elif brain.phase == MosquitoBrain.Phase.TELEGRAPH:
		wing_speed = 73.0 if brain.feint else 24.0
		insect.rotation.x = -.15 - sin(brain.phase_time * PI / brain.stretch_duration) * .52
		insect.rotation.y = lerp_angle(insect.rotation.y, PI if brain.feint else PI*.5, 1-exp(-delta*6))
	elif brain.phase == MosquitoBrain.Phase.OPENING:
		wing_speed = 12.0
		insect.rotation.x = -.08
	elif brain.phase == MosquitoBrain.Phase.DODGE:
		insect.rotation.z = clampf(velocity.x * -30, -.8, .8)
		insect.rotation.x = -.32
	for i in range(wings.size()):
		wings[i].rotation.z = sin(time * wing_speed) * .62 * (-1.0 if i == 0 else 1.0)
		wings[i].rotation.x = .12
	for i in range(forelegs.size()):
		var grooming: float = .26 + sin(time*13)*.17 if brain.phase == MosquitoBrain.Phase.TAUNT else 0.0
		forelegs[i].rotation.z = lerpf(forelegs[i].rotation.z, grooming*(-1 if i == 0 else 1), 1-exp(-delta*12))
	insect.visible = brain.phase != MosquitoBrain.Phase.CAUGHT and brain.phase != MosquitoBrain.Phase.DEAD
	# Short restrained afterimages make a reactive dodge readable.
	trail_timer -= delta
	if brain.dodges!=trail_dodge:
		trail_dodge=brain.dodges
		dodge_trail_active=randf()<.45
		trail_timer=0
	if brain.phase == MosquitoBrain.Phase.DODGE and brain.phase_time < .18 and trail_timer <= 0 and dodge_trail_active and not reduced_motion:
		trail_timer = .06
		make_afterimage()

func make_afterimage() -> void:
	for i in range(afterimages.size()-1,-1,-1):
		if not is_instance_valid(afterimages[i]): afterimages.remove_at(i)
	if reduced_motion or afterimages.size()>=3: return
	var ghost: Node3D = insect.duplicate(0) as Node3D
	ghost.name="DodgeEcho"
	var material := ShaderMaterial.new()
	material.shader=preload("res://shaders/dodge_echo.gdshader")
	material.set_shader_parameter("opacity",.34)
	for mesh in ghost.find_children("*", "GeometryInstance3D", true, false):
		(mesh as GeometryInstance3D).material_override = material
		(mesh as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ghost)
	afterimages.append(ghost)
	var tween := ghost.create_tween()
	tween.tween_method(func(value: float): material.set_shader_parameter("opacity",value),.34,0.0,.22)
	tween.tween_callback(ghost.queue_free)

func update_hand_aim(delta: float) -> void:
	var target_aim: Vector2 = aim if mode == "playing" or desk_menu_active() else Vector2(.76,.87)
	if menu.stage == MenuDirector.Stage.SWAT: target_aim = menu.hit_position
	hand_aim = hand_aim.lerp(target_aim, 1.0 - exp(-delta * 35))

func animate_hands(delta: float) -> void:
	clap_age += delta
	var s: Vector2 = get_viewport().get_visible_rect().size
	var view_depth: float=.72 if desk_menu_active() and mode!="menu" else 1.12
	var pulse: float=.025*sin(clampf(clap_age/.16,0,1)*PI)
	var p: Vector3 = camera.to_local(camera.project_position(hand_aim * s, view_depth+pulse))
	# Aim with the visible palm center, not the wrist origin 39px below it.
	# Move along the aim ray during closure so recoil cannot shift the contact point.
	hands.position = p-hands.basis*(Vector3(0,.030,0)*HAND_MODEL_SCALE)
	hands.position.y -= menu.hand_lower*.85
	var close: float = 0.0
	if clap_age < .065:
		close = lerpf(closing_from, 1.0, ease(clap_age/.065, .4))
	elif brain.held:
		close = 1.0
	else:
		close = move_toward(clap_animation, 0, delta*6.5)
	if menu.stage == MenuDirector.Stage.SWAT:
		close = 1.0-smoothstep(.26,.62,menu.clock)
	clap_animation = close
	var spread: float = lerpf(.215, MIN_HAND_SPREAD, close)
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
	if brain.phase == MosquitoBrain.Phase.TELEGRAPH:
		desired -= 4.0 * sin(brain.phase_time*PI/brain.stretch_duration)
	buzz.volume_db = desired + linear_to_db(maxf(.001,1-buzz_mix))
	buzz_alt.volume_db = desired + linear_to_db(maxf(.001,buzz_mix))
	var pitch: float = 1.0 + sin(time*3.1)*.018 + sin(time*7.73)*.009
	if brain.phase == MosquitoBrain.Phase.DODGE: pitch += .06
	buzz.pitch_scale = lerpf(buzz.pitch_scale,pitch,1-exp(-delta*10))
	buzz_alt.pitch_scale = buzz.pitch_scale*.992

func capture_evidence() -> void:
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://evidence"))
	image.save_png("res://evidence/title.png")
	print("CAPTURED title")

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
