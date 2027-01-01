extends Control
## Paint a responsive branded frame before loading the 3D room and its resources.
const ROOM_PATH: String="res://scenes/main.tscn"
var progress: ProgressBar
var message: Label
var failed: bool=false
func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("08121c"))
	var background:=ColorRect.new();background.color=Color("08121c");background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(background)
	var center:=CenterContainer.new();center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);add_child(center)
	var stack:=VBoxContainer.new();stack.custom_minimum_size=Vector2(360,0);stack.add_theme_constant_override("separation",20);center.add_child(stack)
	var title:=Label.new();title.text="THE LEGENDARY MOSQUITO";title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color",Color("f4d6aa"));title.add_theme_font_size_override("font_size",23);stack.add_child(title)
	message=Label.new();message.text="Preparing the room…";message.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	message.add_theme_color_override("font_color",Color("a5b8c6"));stack.add_child(message)
	progress=ProgressBar.new();progress.custom_minimum_size=Vector2(360,4);progress.show_percentage=false;stack.add_child(progress)
	# Deferred by one painted frame, so resource imports cannot leave a blank window.
	await RenderingServer.frame_post_draw if DisplayServer.get_name()!="headless" else get_tree().process_frame
	var error: Error=ResourceLoader.load_threaded_request(ROOM_PATH)
	if error!=OK: show_failure()
func _process(_delta: float) -> void:
	if failed or message==null: return
	var values: Array=[]
	var status: ResourceLoader.ThreadLoadStatus=ResourceLoader.load_threaded_get_status(ROOM_PATH,values)
	if not values.is_empty(): progress.value=float(values[0])*100
	if status==ResourceLoader.THREAD_LOAD_LOADED:
		set_process(false);message.text="Opening the room…";progress.value=100
		var packed:=ResourceLoader.load_threaded_get(ROOM_PATH) as PackedScene
		if packed==null or get_tree().change_scene_to_packed(packed)!=OK: show_failure()
	elif status==ResourceLoader.THREAD_LOAD_FAILED: show_failure()
func show_failure() -> void:
	failed=true;message.text="Couldn't load the room. Please download the v3 EXE again."
	push_error("Startup failed while loading the packed room: "+ROOM_PATH)
