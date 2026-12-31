extends Control
const PAPER := Color("f5efe6")
const AMBER := Color("d9a965")
const INK := Color("17252b")
var game: Node
var mode: String="menu"
var previous_mode: String=""
var help_open: bool=false
var font: SystemFont
var display_font: SystemFont
var panel: VBoxContainer
var mute_button: Button
var hint_button: Button
var aim:=Vector2.ZERO
var fly:=Vector2.ZERO
var sweat: Array[Dictionary]=[]
var sweat_cooldown: float=0.0

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	font=SystemFont.new();font.font_names=PackedStringArray(["Consolas"])
	display_font=SystemFont.new();display_font.font_names=PackedStringArray(["Georgia"]);display_font.font_weight=700
	panel=VBoxContainer.new();panel.add_theme_constant_override("separation",10);add_child(panel)
	mute_button=make_button("SOUND ON",game.toggle_sound);mute_button.custom_minimum_size=Vector2(130,36);add_child(mute_button)
	hint_button=make_button("?",toggle_help);hint_button.custom_minimum_size=Vector2(36,36);add_child(hint_button)

func make_button(caption: String, action: Callable) -> Button:
	var button:=Button.new();button.text=caption
	button.focus_mode=Control.FOCUS_NONE
	button.custom_minimum_size=Vector2(300,46)
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font",font);button.add_theme_font_size_override("font_size",17)
	var normal:=StyleBoxFlat.new();normal.bg_color=Color(.025,.045,.052,.24)
	normal.content_margin_left=20;normal.content_margin_right=20
	var hover:=normal.duplicate() as StyleBoxFlat;hover.bg_color=AMBER
	var pressed:=hover.duplicate() as StyleBoxFlat;pressed.bg_color=Color("b87c48")
	button.add_theme_stylebox_override("normal",normal)
	button.add_theme_stylebox_override("hover",hover)
	button.add_theme_stylebox_override("pressed",pressed)
	button.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	button.add_theme_color_override("font_color",PAPER)
	button.add_theme_color_override("font_hover_color",INK)
	button.add_theme_color_override("font_pressed_color",INK)
	button.pressed.connect(action)
	return button

func toggle_help() -> void: help_open=not help_open

func rebuild_panel() -> void:
	for child in panel.get_children(): panel.remove_child(child);child.queue_free()
	match mode:
		"paused":
			panel.add_child(make_button("Resume",game.resume_game))
			panel.add_child(make_button("Options",game.open_options.bind("paused")))
			panel.add_child(make_button("Title screen",game.show_title))
			panel.add_child(make_button("Exit",game.exit_game))
		"exhausted":
			panel.add_child(make_button("Try again",game.start_game))
			panel.add_child(make_button("Title screen",game.show_title))

func _process(delta: float) -> void:
	if mode!=previous_mode:
		rebuild_panel();previous_mode=mode
		if mode!="playing": sweat.clear();sweat_cooldown=0
	sweat_cooldown=maxf(0,sweat_cooldown-delta)
	panel.position=Vector2(size.x*.078,size.y*.49)
	panel.visible=mode in ["paused","exhausted"]
	var margin: float=size.x*.06
	mute_button.position=Vector2(size.x-margin-130,size.y*.055)
	hint_button.position=mute_button.position-Vector2(48,0)
	mute_button.visible=mode=="paused";hint_button.visible=mode=="paused"
	for i in range(sweat.size()-1,-1,-1):
		sweat[i].age+=delta
		sweat[i].pos+=sweat[i].velocity*delta
		sweat[i].velocity.y+=190*delta
		if sweat[i].age>=sweat[i].life: sweat.remove_at(i)
	queue_redraw()

func text(value: String,p: Vector2,px: int=16,color: Color=PAPER,face: Font=null) -> void:
	draw_string(font if face==null else face,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,color)

func title(value: String,p: Vector2,px: int) -> void:
	text(value,p+Vector2(2,3),px,Color(.005,.012,.017,.70),display_font)
	text(value,p,px,PAPER,display_font)

func hand_points() -> Array[Vector2]:
	var points: Array[Vector2]=[]
	for pivot in [game.left_pivot,game.right_pivot]:
		points.append(game.camera.unproject_position(pivot.to_global(Vector3(0,.030,.023)*game.HAND_MODEL_SCALE)))
	return points

func spawn_sweat() -> void:
	if game.reduced_motion or mode!="playing" or game.condition.heat<.72 or sweat_cooldown>0: return
	sweat_cooldown=.32
	var points: Array[Vector2]=hand_points()
	for hand in range(2):
		var direction: float=-1 if hand==0 else 1
		sweat.append({"pos":points[hand],"velocity":Vector2(direction*52,-70),"age":0.0,"life":.36,"radius":6.0})
	while sweat.size()>4: sweat.pop_front()

func draw_drop(p: Vector2,radius: float,alpha: float,tilt: float=0.0) -> void:
	draw_set_transform(p,tilt,Vector2.ONE)
	var shape:=PackedVector2Array([Vector2(0,-1.2),Vector2(.51,-.30),Vector2(.62,.30),Vector2(.40,.78),Vector2(0,.94),Vector2(-.43,.71),Vector2(-.60,.24),Vector2(-.43,-.34)])
	for i in range(shape.size()): shape[i]*=radius
	draw_colored_polygon(shape,Color(.40,.78,.94,alpha))
	draw_polyline(PackedVector2Array([Vector2(-.17,-.40)*radius,Vector2(-.32,.02)*radius,Vector2(-.23,.41)*radius]),Color(.91,.98,1,alpha*.88),1.5,true)
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func draw_clock() -> void:
	var p:=Vector2(size.x*.045,size.y*.042)
	var box:=Vector2(177,68)
	var shape:=PackedVector2Array([p+Vector2(6,0),p+Vector2(box.x-6,0),p+Vector2(box.x,6),p+box-Vector2(0,6),p+box-Vector2(6,0),p+Vector2(6,box.y),p+Vector2(0,box.y-6),p+Vector2(0,6)])
	draw_colored_polygon(shape,Color(.009,.020,.026,.86))
	var urgent: float=game.condition.urgency()
	var glow: Color=AMBER.lerp(Color("ef6650"),urgent)
	if urgent>0 and not game.reduced_motion: glow=glow.darkened((.5+.5*sin(game.time*3.5))*urgent*.16)
	draw_line(p+Vector2(8,2),p+Vector2(box.x-8,2),Color(glow,.30),1,true)
	var label: String=game.condition.clock_text()
	text(label,p+Vector2(14,33),26,Color(glow,.18))
	text(label,p+Vector2(12,31),26,glow)
	text("DEADLINE 3:00 AM",p+Vector2(13,55),11,Color(glow,.72))

func _draw() -> void:
	if game==null: return
	var x: float=size.x*.078
	match mode:
		"menu":
			title("THE LEGENDARY",Vector2(x+2,size.y*.095),18)
			title("MOSQUITO",Vector2(x-2,size.y*.184),int(size.y*.082))
		"paused":
			draw_rect(Rect2(Vector2.ZERO,size),Color(.008,.018,.024,.25))
			title("A MOMENT OF PEACE.",Vector2(x,size.y*.32),40)
			if help_open: text("Let it get careless. Then don't stop at one clap.",Vector2(x,size.y*.89),14,AMBER)
		"exhausted":
			draw_rect(Rect2(Vector2.ZERO,size),Color(.008,.018,.024,.35))
			title("TIME'S UP.",Vector2(x,size.y*.34),64)
			text("3:00 AM / EXHAUSTED",Vector2(x,size.y*.41),18,AMBER)
		"playing":
			var sleepy: float=game.condition.sleepiness()
			if sleepy>0:
				var upper:=PackedVector2Array([Vector2.ZERO,Vector2(size.x,0)])
				var lower:=PackedVector2Array([Vector2(0,size.y),size])
				for i in range(32,-1,-1):
					var px: float=size.x*i/32.0
					var edge: float=(1-pow((px/size.x-.5)*2,2))*size.y*.075*sleepy
					upper.append(Vector2(px,edge));lower.append(Vector2(px,size.y-edge))
				draw_colored_polygon(upper,Color(.006,.012,.021,.35));draw_colored_polygon(lower,Color(.006,.012,.021,.35))
			draw_clock()
			var heat: float=game.condition.heat
			var color: Color=Color("72c7e7").lerp(AMBER,smoothstep(.25,.68,heat)).lerp(Color("df604b"),smoothstep(.70,1.0,heat))
			var center:=Vector2(size.x*.5,size.y*.84)
			draw_arc(center,47,PI*.13,PI*.87,40,Color(.55,.70,.77,.18),2,true)
			if heat>.01: draw_arc(center,47,PI*.13,lerpf(PI*.13,PI*.87,heat),40,Color(color,.68),4,true)
			for particle in sweat: draw_drop(particle.pos,particle.radius,1.0-particle.age/particle.life,particle.velocity.x*.003)
			if game.brain.phase==MosquitoBrain.Phase.CAUGHT and game.brain.hold_clock>.55:
				var value: String="...still alive."
				text(value,Vector2((size.x-font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x)*.5,size.y*.88),17,AMBER)
