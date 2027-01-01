extends RefCounted
## Separate convex contact shapes preserve each digit instead of flattening the skin.
const LAYER: int = 128
const MARGIN: float = .00035
const SHAPE_NAMES: Array[String] = ["IndexProximal","IndexMiddle","IndexTip","MiddleProximal","MiddleMiddle","MiddleTip","RingProximal","RingMiddle","RingTip","PinkyProximal","PinkyMiddle","PinkyTip","ThumbMetacarpal","ThumbProximal","ThumbTip","PalmRadialLower","PalmRadialUpper","PalmUlnarLower","PalmUlnarUpper"]
var left: AnimatableBody3D
var right: AnimatableBody3D
var last_blocked: bool = false
var last_clearance: float = 0.0
var pairs: Array[Dictionary] = []
var contact_offsets := PackedFloat32Array([0,0,0,0,0,0])
var cached_digit_relative:=Transform3D.IDENTITY
var cached_closing: float=-1

func configure_pairs(collision_root: Node3D) -> void:
	# A finger touching must stop that pair, not the palm and every other finger.
	var groups := [[0,1,2],[3,4,5],[6,7,8],[9,10,11],[13],[14]]
	for i in range(groups.size()):
		var bodies: Array[AnimatableBody3D] = []
		for original in [left,right]:
			var body := AnimatableBody3D.new()
			body.sync_to_physics = false
			body.collision_layer = 1 << (8+i)
			body.collision_mask = body.collision_layer
			collision_root.add_child(body)
			for shape_index in groups[i]:
				var source := original.get_child(shape_index) as CollisionShape3D
				var shape := CollisionShape3D.new()
				shape.shape = source.shape
				body.add_child(shape)
				source.disabled = true
			bodies.append(body)
		pairs.append({"left":bodies[0],"right":bodies[1]})

func resolve_digits(left_pivot: Node3D, right_pivot: Node3D, closing: float) -> PackedFloat32Array:
	if closing<=.55:
		contact_offsets.fill(0);cached_closing=-1
		return contact_offsets
	var relative: Transform3D = right_pivot.global_transform.affine_inverse()*left_pivot.global_transform
	if is_equal_approx(closing,cached_closing) and relative.is_equal_approx(cached_digit_relative): return contact_offsets
	cached_digit_relative=relative;cached_closing=closing
	var inward := Vector3(0,0,-1)
	var relative_direction: Vector3 = relative.basis*inward-inward
	for i in range(pairs.size()):
		var reach: float = .024 if i<4 else (.008 if i==4 else .014)
		var requested: float = reach*smoothstep(.55,1.0,closing)
		var query := PhysicsTestMotionParameters3D.new()
		query.from = relative
		query.motion = relative_direction*requested
		query.margin = .00015
		var result := PhysicsTestMotionResult3D.new()
		var hit: bool = PhysicsServer3D.body_test_motion(pairs[i].left.get_rid(),query,result)
		var distance: float = requested
		if hit and query.motion.length_squared()>.00000001:
			distance *= clampf(result.get_travel().dot(query.motion)/query.motion.length_squared(),0,1)
		contact_offsets[i] = distance
	return contact_offsets

func make_body(pivot: Node3D, mesh: MeshInstance3D, mirrored: bool, model_scale: float, collision_root: Node3D) -> AnimatableBody3D:
	var body := AnimatableBody3D.new()
	body.name = str(pivot.name)+"Contact"
	body.sync_to_physics = false
	body.collision_layer = LAYER
	body.collision_mask = LAYER
	# Keep the collision reference fixed. Moving both query bodies every render frame
	# would leave the physics broad phase one tick behind the displayed hands.
	collision_root.add_child(body)
	var regions: Array[PackedVector3Array] = []
	for i in range(SHAPE_NAMES.size()): regions.append(PackedVector3Array())
	var relative: Transform3D = pivot.global_transform.affine_inverse() * mesh.global_transform
	var fingers := [Vector3(-.049*.85,.064,.108),Vector3(-.015*.85,.075,.122),Vector3(.019*.85,.069,.115),Vector3(.047*.85,.049,.088)]
	for surface in range(mesh.mesh.get_surface_count()):
		if not mesh.mesh.surface_get_material(surface).resource_name.begins_with("Skin / Anatomical"):
			continue
		var arrays: Array = mesh.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var sampled: Dictionary = {}
		for vi in range(vertices.size()):
			var ready: Vector3 = vertices[vi]
			var point: Vector3 = relative * ready
			var source: Vector3 = point / model_scale
			if mirrored: source.x = -source.x
			# Distal pad plus both lower phalanges get individual hulls.
			var region: int
			var neighbours: Array[int] = []
			if source.x < -.052*.85 and source.y < .102:
				region = 12 if source.y < -.004 else (13 if source.y < .045 else 14)
				if absf(source.y+.004)<.002: neighbours.append(12 if region==13 else 13)
				if absf(source.y-.045)<.002: neighbours.append(13 if region==14 else 14)
			elif source.y > .042:
				var finger: int = 0
				var nearest: float = INF
				for i in range(4):
					var distance: float = absf(source.x-fingers[i].x)
					if distance < nearest:
						nearest = distance
						finger = i
				var along: float = (source.y-fingers[finger].y)/fingers[finger].z
				var segment: int = 0 if along < .38 else (1 if along < .70 else 2)
				region = finger*3+segment
				if absf(along-.38)*fingers[finger].z<.002: neighbours.append(finger*3+(0 if segment==1 else 1))
				if absf(along-.70)*fingers[finger].z<.002: neighbours.append(finger*3+(1 if segment==2 else 2))
			else:
				region = 15+(0 if source.x<0 else 2)+(0 if source.y<-.020 else 1)
			var cell := Vector3i((point/.0005).round())
			var key := Vector4i(cell.x,cell.y,cell.z,region)
			if not sampled.has(key):
				sampled[key] = true
				regions[region].append(point)
				for neighbour in neighbours: regions[neighbour].append(point)
	for i in range(regions.size()):
		if regions[i].size() < 4: continue
		var shape := ConvexPolygonShape3D.new()
		shape.points = regions[i]
		var collider := CollisionShape3D.new()
		collider.name = SHAPE_NAMES[i]
		collider.shape = shape
		body.add_child(collider)
	return body

func resolve_spread(hands: Node3D, left_pivot: Node3D, right_pivot: Node3D, requested: float) -> float:
	if requested>.18:
		left_pivot.position.x=-requested;right_pivot.position.x=requested
		last_blocked=false;last_clearance=0
		return requested
	# Sweep one intact hand towards the other, then share the stopping distance.
	# Rotations are already the requested pose; no contact deformation is applied.
	var right_inverse: Transform3D = right_pivot.global_transform.affine_inverse()
	var sweep_basis: Basis = right_inverse.basis * hands.global_basis
	var start: Transform3D = right_inverse * left_pivot.global_transform
	var outer: float = maxf(.25,requested)
	start.origin += sweep_basis * Vector3(-(outer-requested),0,0)
	var parameters := PhysicsTestMotionParameters3D.new()
	parameters.from = start
	parameters.motion = sweep_basis * Vector3(outer-requested,0,0)
	parameters.margin = MARGIN
	parameters.recovery_as_collision = true
	var result := PhysicsTestMotionResult3D.new()
	last_blocked = PhysicsServer3D.body_test_motion(left.get_rid(),parameters,result)
	var resolved: float = requested
	if last_blocked:
		var travel: Vector3 = sweep_basis.inverse() * result.get_travel()
		resolved += maxf(0.0,outer-requested-travel.x)*.5
	last_clearance = resolved-requested
	left_pivot.position.x = -resolved
	right_pivot.position.x = resolved
	return resolved
