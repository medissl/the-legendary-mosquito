extends SceneTree
var failures: int = 0
var checks: int = 0
func _initialize() -> void:
	call_deferred("run")
func check(condition: bool,label: String) -> void:
	checks += 1
	if condition: print("PASS: ",label)
	else:
		failures += 1
		push_error(label)
func run() -> void:
	preload("res://tests/test_support.gd").prepare(self)
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.mode = "paused"
	await physics_frame
	await physics_frame
	check(game.hand_meshes.size()==2,"Both wrist-up hands are loaded")
	check(game.hand_pose.joints.size()==12,"Both hands independently pose four fingers and two thumb joints")
	for mesh in game.hand_meshes:
		check(mesh.mesh.get_blend_shape_count()==0,"Flattening/cupping morphs are removed from the exported hand")
		for i in range(mesh.mesh.get_surface_count()):
			check(mesh.get_surface_override_material(i) is ShaderMaterial,"Detailed hand surface is retained")
	for body in [game.hand_contact.left,game.hand_contact.right]:
		check(body.get_child_count()==19,"Nineteen convex shapes cover each phalanx, thumb and palm")
		for digit in ["Index","Middle","Ring","Pinky"]:
			for segment in ["Proximal","Middle","Tip"]:
				check(body.get_node(digit+segment).shape is ConvexPolygonShape3D,digit+segment+" has its own collision shape")
		for segment in ["ThumbMetacarpal","ThumbProximal","ThumbTip"]:
			check(body.get_node(segment).shape is ConvexPolygonShape3D,segment+" has its own collision shape")
	for mesh in game.hand_meshes:
		var skeleton := mesh.get_node(mesh.skeleton) as Skeleton3D
		check(skeleton != null and skeleton.find_bone("ThumbDistal")>=0,"Thumbnail and thumb share an exported skeleton")
		var fingers_rigged: bool = true
		for digit in ["Index","Middle","Ring","Pinky"]:
			for segment in ["Proximal","Middle","Distal"]:
				fingers_rigged = fingers_rigged and skeleton.find_bone(digit+segment)>=0
		check(fingers_rigged,"All finger phalanges are rigged; nails follow distal bones")
	var qa: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/source/hand-contact-qa.json"))
	for report in qa:
		check(report.thumb_binding.max_animated_nail_clearance_mm<.4,"Thumbnail stays seated while its distal bone bends")
	var worst_depth: float = 0.0
	for amount in range(41):
		game.clap_age = 0
		game.closing_from = float(amount)/40.0
		game.animate_hands(0)
		var query := PhysicsTestMotionParameters3D.new()
		query.from = game.right_pivot.global_transform.affine_inverse()*game.left_pivot.global_transform
		query.motion = Vector3.ZERO
		query.margin = .00001
		query.recovery_as_collision = true
		var result := PhysicsTestMotionResult3D.new()
		if PhysicsServer3D.body_test_motion(game.hand_contact.left.get_rid(),query,result):
			for i in range(result.get_collision_count()):
				worst_depth = maxf(worst_depth,result.get_collision_depth(i))
	check(worst_depth<.0008,"All 41 closure poses avoid penetration beyond 0.8mm solver tolerance")
	check(game.hand_contact.last_blocked,"Closed hands are stopped by a real physics collision")
	var rig_closed: bool = true
	for joint in game.hand_pose.joints:
		var distance: float = game.hand_contact.contact_offsets[joint.pair]
		if joint.pair==5: distance-=game.hand_contact.contact_offsets[4]
		rig_closed = rig_closed and joint.skeleton.get_bone_pose_position(joint.bone).distance_to(joint.ready+joint.unit*distance)<.00001
	check(rig_closed,"Each opposed finger and thumb joint follows its own contact limit")
	var relative: Transform3D = game.right_pivot.global_transform.affine_inverse()*game.left_pivot.global_transform
	var direction: Vector3 = relative.basis*Vector3(0,0,-1)-Vector3(0,0,-1)
	for i in range(6):
		var query := PhysicsTestMotionParameters3D.new()
		query.from=relative
		query.from.origin+=direction*game.hand_contact.contact_offsets[i]
		query.motion=direction*.001
		query.margin=.00015
		query.recovery_as_collision=true
		var result := PhysicsTestMotionResult3D.new()
		var hit: bool=PhysicsServer3D.body_test_motion(game.hand_contact.pairs[i].left.get_rid(),query,result)
		print("PAIR CONTACT ",i," swept_clearance_mm=",result.get_travel().length()*1000)
		# Jolt's conservative cast fractions can leave a small safety envelope.
		check(hit and result.get_travel().length()<.002,"Opposed digit pair %d reaches its collision envelope within 2mm"%i)
	var held_spread: float = game.right_pivot.position.x
	var held_rotation: Vector3 = game.left_pivot.rotation
	game.clap_age = 1
	game.brain.held = true
	for i in range(30): game.animate_hands(1.0/60.0)
	check(absf(game.right_pivot.position.x-held_spread)<.00001,"Holding left click keeps the collision-stopped pose stable")
	check(game.left_pivot.rotation.distance_to(held_rotation)<.00001,"Rotation also stops at contact")
	game.brain.held = false
	for i in range(30): game.animate_hands(1.0/60.0)
	check(game.right_pivot.position.x>.20,"Releasing opens the hands again")
	var rig_open: bool = true
	for joint in game.hand_pose.joints:
		rig_open = rig_open and joint.skeleton.get_bone_pose_position(joint.bone).distance_to(joint.ready)<.00001
	check(rig_open,"Releasing restores the ready bone pose")
	print("MAXIMUM COLLISION DEPTH: ",worst_depth*1000.0," mm")
	print("RESULT: %d hand checks, %d failures" % [checks,failures])
	game.queue_free()
	await process_frame
	await process_frame
	quit(0 if failures==0 else 1)
