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
var title_lockup: Control
var armor_fade:=Vector3.ONE

class TitleLockup:
	extends Control
	var serif: Font
	var sans: Font
	var age: float=0
	var reduce: bool=false
	func _process(delta: float) -> void:
		age+=delta
		var breathe: float=0 if reduce else .5-.5*cos(age*PI/4)
		scale=Vector2.ONE*(1+breathe*.015);position.y=base_y()-breathe*2;queue_redraw()
	func base_y() -> float: return get_viewport_rect().size.y*.08
	func _draw() -> void:
		var label: String="THE LEGENDARY";var x: float=2
		for c in label:
			draw_string(sans,Vector2(x,0),c,HORIZONTAL_ALIGNMENT_LEFT,-1,19,Color("f4a261"))
			x+=sans.get_string_size(c,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x+8
		var word: String="MOSQUITO";var px: int=104
		draw_string(serif,Vector2(2,108),word,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color(.005,.010,.018,.75))
		draw_string_outline(serif,Vector2(0,104),word,HORIZONTAL_ALIGNMENT_LEFT,-1,px,8,Color("0b1621"))
		draw_string(serif,Vector2(0,104),word,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color("fff8f0"))
		draw_line(Vector2(3,123),Vector2(116,123),Color("e63946"),2,true)

class EditorialItem:
	extends Button
	var caption: String
	var face: Font
	var progress: float=0
	var motion: bool=true
	var animation: Tween
	func _ready() -> void:
		for style in ["normal","hover","pressed","focus"]: add_theme_stylebox_override(style,StyleBoxEmpty.new())
		mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
		mouse_entered.connect(update_hover);mouse_exited.connect(update_hover)
		focus_entered.connect(update_hover);focus_exited.connect(update_hover)
	func update_hover() -> void:
		if animation and animation.is_running(): animation.kill()
		var target: float=1 if is_hovered() or has_focus() else 0
		if not motion: progress=target;queue_redraw();return
		animation=create_tween();animation.tween_method(set_progress,progress,target,.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	func set_progress(value: float) -> void: progress=value;queue_redraw()
	func _draw() -> void:
		var width: float=face.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x
		var x: float=(size.x-width)*.5+12*progress
		var y: float=size.y*.68
		draw_string(face,Vector2(x,y),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,24,Color("94a3b8").lerp(Color("ffb703"),progress))
		if progress>.01: draw_line(Vector2(x-32,y-8),Vector2(x-14,y-8),Color(Color("e63946"),progress),2,true)

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	font=SystemFont.new();font.font_names=PackedStringArray(["Consolas"])
	display_font=SystemFont.new();display_font.font_names=PackedStringArray(["Georgia"]);display_font.font_weight=700
	var eyebrow:=SystemFont.new();eyebrow.font_names=PackedStringArray(["Arial Narrow","Bahnschrift SemiCondensed","Arial"]);eyebrow.font_weight=600
	var logo:=SystemFont.new();logo.font_names=PackedStringArray(["Impact","Bahnschrift Condensed","Arial Black"]);logo.font_weight=800
	logo.multichannel_signed_distance_field=true;logo.msdf_pixel_range=16;logo.msdf_size=128
	title_lockup=TitleLockup.new();title_lockup.serif=logo;title_lockup.sans=eyebrow;title_lockup.mouse_filter=Control.MOUSE_FILTER_IGNORE;add_child(title_lockup)
	panel=VBoxContainer.new();panel.add_theme_constant_override("separation",10);add_child(panel)
	mute_button=make_button("SOUND: ON",game.toggle_sound);mute_button.custom_minimum_size=Vector2(145,36);add_child(mute_button)
	mute_button.icon=load("res://assets/icons/speaker.svg");mute_button.add_theme_color_override("icon_hover_color",Color("ffb703"))
	hint_button=make_button("?",toggle_help);hint_button.custom_minimum_size=Vector2(36,36);add_child(hint_button)

func make_button(caption: String, action: Callable) -> Button:
	var button:=Button.new();button.text=caption
	button.focus_mode=Control.FOCUS_NONE
	button.custom_minimum_size=Vector2(300,46)
	button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font",font);button.add_theme_font_size_override("font_size",17)
	var normal:=StyleBoxFlat.new();normal.bg_color=Color(0,0,0,0)
	normal.content_margin_left=20;normal.content_margin_right=20
	var hover:=normal.duplicate() as StyleBoxFlat
	var pressed:=hover.duplicate() as StyleBoxFlat
	button.add_theme_stylebox_override("normal",normal)
	button.add_theme_stylebox_override("hover",hover)
	button.add_theme_stylebox_override("pressed",pressed)
	button.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
	button.add_theme_color_override("font_color",PAPER)
	button.add_theme_color_override("font_hover_color",Color("ffb703"))
	button.add_theme_color_override("font_pressed_color",AMBER)
	button.pressed.connect(action)
	return button

func toggle_help() -> void: help_open=not help_open

func pause_item(caption: String,action: Callable) -> Button:
	var item:=EditorialItem.new();item.caption=caption;item.face=font;item.motion=not game.reduced_motion
	item.text=caption
	for color in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]: item.add_theme_color_override(color,Color(0,0,0,0))
	item.custom_minimum_size=Vector2(340,48);item.focus_mode=Control.FOCUS_ALL;item.pressed.connect(action)
	return item

func rebuild_panel() -> void:
	for child in panel.get_children(): panel.remove_child(child);child.queue_free()
	match mode:
		"paused":
			panel.add_child(pause_item("Resume",game.resume_game))
			panel.add_child(pause_item("Options",game.open_options.bind("paused")))
			panel.add_child(pause_item("Title Screen",game.show_title))
			panel.add_child(pause_item("Exit",game.exit_game))
		"exhausted":
			panel.add_child(make_button("Try again",game.start_game))
			panel.add_child(make_button("Title screen",game.show_title))

func _process(delta: float) -> void:
	if mode!=previous_mode:
		rebuild_panel();previous_mode=mode
		if mode!="playing": sweat.clear();sweat_cooldown=0
	sweat_cooldown=maxf(0,sweat_cooldown-delta)
	for i in range(3): armor_fade[i]=move_toward(armor_fade[i],1.0 if game.brain.hp>3-i else .16,delta*3)
	panel.position=Vector2(size.x*.5-170,size.y*.39)
	panel.visible=mode in ["paused","exhausted"]
	title_lockup.visible=mode=="menu";title_lockup.position.x=size.x*.065;title_lockup.reduce=game.reduced_motion
	var margin: float=size.x*.06
	mute_button.position=Vector2(size.x-margin-145,size.y*.055)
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
	# Three quiet silhouettes, rather than a conventional boss health bar.
	for i in range(3):
		var origin: Vector2=p+Vector2(22+i*37,85)
		var color:=Color(glow,armor_fade[i]*.8)
		if i==0:
			draw_colored_polygon(PackedVector2Array([origin+Vector2(-11,5),origin+Vector2(0,-6),origin+Vector2(11,5)]),color)
		elif i==1:
			draw_colored_polygon(PackedVector2Array([origin+Vector2(-9,-5),origin+Vector2(9,-5),origin+Vector2(7,7),origin+Vector2(-7,7)]),color)
			draw_line(origin+Vector2(-11,-6),origin+Vector2(-12,0),color,3);draw_line(origin+Vector2(11,-6),origin+Vector2(12,0),color,3)
		else:
			draw_polyline(PackedVector2Array([origin+Vector2(-7,-5),origin+Vector2(7,-5),origin+Vector2(8,7),origin+Vector2(2,7),origin,origin+Vector2(-2,7),origin+Vector2(-8,7),origin+Vector2(-7,-5)]),color,2,true)
		if game.brain.hp<=3-i: draw_line(origin+Vector2(-8,9),origin+Vector2(8,-8),Color("e63946"),1.5,true)

func _draw() -> void:
	if game==null: return
	var x: float=size.x*.078
	match mode:
		"paused":
			var heading: String="A MOMENT OF PEACE."
			var width: float=display_font.get_string_size(heading,HORIZONTAL_ALIGNMENT_LEFT,-1,44).x
			title(heading,Vector2((size.x-width)*.5,size.y*.24),44)
			var stats: String="Current Time: %s  •  Missed Claps: %d"%[game.condition.clock_text(),game.brain.misses]
			text(stats,Vector2((size.x-font.get_string_size(stats,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x)*.5,size.y*.30),15,Color("94a3b8"))
			if help_open: text("Creep toward a perch. Fast hands and missed claps scare it. Four hits.",Vector2(x,size.y*.89),14,AMBER)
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
			if game.mouse_speed>MosquitoBrain.STEALTH_SPEED_THRESHOLD and not game.reduced_motion:
				for point in hand_points():
					for i in range(3):
						var p: Vector2=point+Vector2(-30-i*8,18+i*8)
						draw_line(p,p+Vector2(-18,-7),Color(.65,.82,.94,.28),1.5,true)
			var heat: float=game.condition.heat
			var color: Color=Color("72c7e7").lerp(AMBER,smoothstep(.25,.68,heat)).lerp(Color("df604b"),smoothstep(.70,1.0,heat))
			var center:=Vector2(size.x*.5,size.y*.84)
			draw_arc(center,47,PI*.13,PI*.87,40,Color(.55,.70,.77,.18),2,true)
			if heat>.01: draw_arc(center,47,PI*.13,lerpf(PI*.13,PI*.87,heat),40,Color(color,.68),4,true)
			for particle in sweat: draw_drop(particle.pos,particle.radius,1.0-particle.age/particle.life,particle.velocity.x*.003)
