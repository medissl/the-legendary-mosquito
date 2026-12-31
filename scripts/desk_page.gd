extends Node3D
## Printed UI rendered onto the actual clipboard/notebook, not a screen panel.
class PrintedPage:
	extends Control
	var page: Node
	func _draw() -> void: page.draw_paper(self)
var game: Node
var page_mode: String = ""
var overlay_mode: bool = false
var hover_action: String=""
var viewport: SubViewport
var paper: PrintedPage
var surface: MeshInstance3D
var material: StandardMaterial3D
var physical_size := Vector2(.62,.86)
var pixel_size := Vector2(768,1080)
var mono: SystemFont
var bold: SystemFont
var row_rects: Dictionary[String,Rect2] = {}
const INK := Color("243136")
const RED := Color("994c3b")

func _ready() -> void:
	mono=SystemFont.new();mono.font_names=PackedStringArray(["Consolas"])
	bold=SystemFont.new();bold.font_names=mono.font_names;bold.font_weight=700
	viewport=SubViewport.new();viewport.transparent_bg=false
	viewport.disable_3d=true;viewport.gui_disable_input=true
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(viewport)
	paper=PrintedPage.new();paper.page=self;paper.mouse_filter=Control.MOUSE_FILTER_IGNORE
	viewport.add_child(paper)
	surface=MeshInstance3D.new();surface.mesh=QuadMesh.new()
	surface.layers=8
	material=StandardMaterial3D.new();material.roughness=.92
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	material.albedo_texture=viewport.get_texture()
	surface.material_override=material
	add_child(surface)
	var reading_light:=OmniLight3D.new()
	reading_light.position=Vector3(0,0,.60)
	reading_light.light_color=Color("fff0d7")
	reading_light.light_energy=.85;reading_light.omni_range=1.8
	reading_light.light_cull_mask=8
	reading_light.layers=8
	add_child(reading_light)
	visible=false

func configure(value: String, overlay: bool, camera: Camera3D, table_position: Vector3) -> void:
	if value==page_mode and overlay==overlay_mode:
		if overlay and visible: global_transform=camera.global_transform;position=camera.to_global(Vector3(0,0,-1.3))
		return
	page_mode=value;overlay_mode=overlay
	visible=page_mode in ["options","creator"]
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS if visible else SubViewport.UPDATE_DISABLED
	if not visible: return
	if page_mode=="options":
		physical_size=Vector2(.62,.86);pixel_size=Vector2(768,1080)
		row_rects={"sound":Rect2(65,270,638,135),"graphics":Rect2(65,465,638,135),"motion":Rect2(65,660,638,135),"back":Rect2(450,907,250,100)}
	else:
		physical_size=Vector2(.62,.38);pixel_size=Vector2(1024,640)
		row_rects={"github":Rect2(64,370,590,96),"back":Rect2(713,508,252,88)}
	viewport.size=Vector2i(pixel_size);paper.size=pixel_size
	(surface.mesh as QuadMesh).size=physical_size
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED if overlay else BaseMaterial3D.SHADING_MODE_PER_PIXEL
	if overlay:
		global_transform=camera.global_transform
		position=camera.to_global(Vector3(0,0,-1.3))
		physical_size=Vector2(.62,.86)
		(surface.mesh as QuadMesh).size=physical_size
	else:
		global_position=table_position+(Vector3(.16,.908,.04) if page_mode=="options" else Vector3(-.535,.894,.425))
		rotation=Vector3(-PI/2,0,0)
	paper.queue_redraw()

func point(uv: Vector2) -> Vector3:
	return surface.to_global(Vector3((uv.x-.5)*physical_size.x,(.5-uv.y)*physical_size.y,0))

func anchor(action: String) -> Vector3:
	var r: Rect2=row_rects[action]
	return point(Vector2(r.position.x+r.size.x*.85,r.get_center().y)/pixel_size)+global_basis.z*.012

func update_layout(camera: Camera3D, size: Vector2) -> void:
	if not visible: return
	for action in row_rects:
		var r: Rect2=row_rects[action]
		var low:=Vector2(INF,INF);var high:=Vector2(-INF,-INF)
		for p in [r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]:
			var screen: Vector2=camera.unproject_position(point(p/pixel_size))
			low=low.min(screen);high=high.max(screen)
		MenuDirector.prop_rects[action]=Rect2(low/size,(high-low)/size)
		MenuDirector.prop_anchors[action]=camera.unproject_position(anchor(action))/size
	paper.queue_redraw()

func mouse_action(camera: Camera3D, uv: Vector2, size: Vector2) -> String:
	if not visible or not overlay_mode: return ""
	var normal: Vector3=global_basis.z.normalized()
	var hit=Plane(normal,normal.dot(global_position)).intersects_ray(camera.project_ray_origin(uv*size),camera.project_ray_normal(uv*size))
	if not hit is Vector3: return ""
	var local: Vector3=surface.to_local(hit)
	var p:=Vector2(local.x/physical_size.x+.5,.5-local.y/physical_size.y)*pixel_size
	for action in row_rects:
		if row_rects[action].has_point(p): return action
	return ""

func write(canvas: Control, value: String, p: Vector2, size: int=44, color: Color=INK, strong: bool=false) -> void:
	canvas.draw_string(bold if strong else mono,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func draw_paper(canvas: Control) -> void:
	if page_mode not in ["options","creator"] or not row_rects.has("back"): return
	canvas.draw_rect(Rect2(Vector2.ZERO,pixel_size),Color("d6c9a9"))
	for y in range(45,int(pixel_size.y),54): canvas.draw_line(Vector2(42,y),Vector2(pixel_size.x-38,y),Color(.19,.26,.29,.09),1,true)
	if page_mode=="options":
		write(canvas,"OPTIONS",Vector2(64,160),78,INK,true)
		var captions: Dictionary={"sound":"SOUND","graphics":"GRAPHICS","motion":"MOTION"}
		var values: Dictionary={"sound":"OFF" if game.muted else "ON","graphics":["LOW","BALANCED","HIGH"][game.quality_level],"motion":"REDUCED" if game.reduced_motion else "FULL"}
		for action in captions:
			var r: Rect2=row_rects[action]
			var hovered: bool=(game.menu.landed and game.menu.landing_action==action) or (overlay_mode and hover_action==action)
			if hovered: canvas.draw_line(r.position+Vector2(0,112),r.end+Vector2(0,-23),Color("a5763e"),4,true)
			write(canvas,captions[action],r.position+Vector2(8,54),44,INK,true)
			write(canvas,values[action],r.position+Vector2(8,105),38,Color("755a3c"))
	else:
		write(canvas,"Medianto Susilo",Vector2(68,112),64,INK,true)
		write(canvas,"I turn silly ideas into small games.",Vector2(70,220),36)
		write(canvas,"Thanks for playing this one.",Vector2(70,282),36)
		write(canvas,"github.com/medissl",Vector2(70,428),44,INK,true)
		canvas.draw_line(Vector2(70,443),Vector2(527,443),INK,2,true)
	var back: Rect2=row_rects.back
	canvas.draw_rect(back.grow(-4),RED,false,3)
	write(canvas,"[ BACK ]",back.position+Vector2(10,back.size.y*.67),43,RED,true)
