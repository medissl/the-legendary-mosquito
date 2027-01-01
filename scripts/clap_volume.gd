extends Area3D
## The physical Area and same-frame sweep use the same palm ellipse. The sweep
## avoids the physics server's one-tick overlap latency on a fast cursor movement.
const RADII:=MosquitoBrain.PALM_RADII
var camera: Camera3D
var hurt_area: Area3D
var active: bool=false
var local_radius:=Vector3.ONE

func _ready() -> void:
	name="PalmClapVolume";collision_layer=0;collision_mask=1<<16;monitoring=true
	var shape:=ConvexPolygonShape3D.new()
	var points:=PackedVector3Array()
	for latitude in range(9):
		var a: float=PI*latitude/8
		for longitude in range(16):
			var b: float=TAU*longitude/16
			points.append(Vector3(sin(a)*cos(b),cos(a),sin(a)*sin(b)))
	shape.points=points
	var collider:=CollisionShape3D.new();collider.name="CollisionShape3D";collider.shape=shape;add_child(collider)
	hurt_area=Area3D.new();hurt_area.name="MosquitoHurtArea"
	hurt_area.collision_layer=1<<16;hurt_area.collision_mask=0;hurt_area.monitoring=false
	var hurt:=CollisionShape3D.new();var sphere:=SphereShape3D.new();sphere.radius=.006;hurt.shape=sphere
	hurt_area.add_child(hurt);add_child(hurt_area)

func update_volume(aim: Vector2, target: Vector2, distance: float, enabled_value: bool) -> void:
	active=enabled_value
	var size: Vector2=camera.get_viewport().get_visible_rect().size
	var center: Vector3=camera.project_position(aim*size,distance)
	local_radius=Vector3(center.distance_to(camera.project_position((aim+Vector2(RADII.x,0))*size,distance)),center.distance_to(camera.project_position((aim+Vector2(0,RADII.y))*size,distance)),.20)
	global_transform=Transform3D(camera.global_basis.scaled(local_radius),center)
	hurt_area.global_transform=Transform3D(Basis.IDENTITY,camera.project_position(target*size,distance))
	$CollisionShape3D.set_deferred("disabled",not active)

func contains(aim: Vector2, target: Vector2) -> bool:
	# Equivalent to projecting the Area's ellipsoid at the insect's current depth.
	# Brain interpolates cursor/flight at 120 Hz, so this also tests swept contact.
	return ((aim-target)/RADII).length_squared()<=1.0
