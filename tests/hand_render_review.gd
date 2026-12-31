extends SceneTree
var game: Node3D
func _initialize() -> void:
	call_deferred("run")
func shot(label: String) -> void:
	game.update_wrist_fade()
	await RenderingServer.frame_post_draw
	var prefix: String = "plain-" if "--plain" in OS.get_cmdline_user_args() else ""
	root.get_texture().get_image().save_png("res://evidence/"+prefix+label+".png")
	print("CAPTURED ",label)
	if label == "hand-dorsal-detail": game.actor_view.get_texture().get_image().save_png("res://evidence/hand-actor-layer.png")
func run() -> void:
	preload("res://tests/test_support.gd").prepare(self)
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	if "--plain" in OS.get_cmdline_user_args():
		for mesh in game.hand_meshes:
			var material := StandardMaterial3D.new()
			material.albedo_color = Color(.60,.41,.31)
			material.roughness = .65
			for surface in range(mesh.mesh.get_surface_count()): mesh.set_surface_override_material(surface,material)
	game.get_window().focus_exited.disconnect(game.on_focus_lost)
	game._start_round()
	await process_frame
	game.set_process(false)
	game.hud.hide()
	game.insect.hide()
	game.hand_aim = Vector2(.5,.65)
	game.clap_age = 10
	game.brain.held = false
	game.animate_hands(0)
	await create_timer(1.2).timeout
	await shot("hands-ready")
	game.hands.scale = Vector3.ONE*1.8
	game.left_pivot.hide()
	game.right_pivot.position = Vector3.ZERO
	game.right_pivot.rotation = Vector3(.02,.05,0)
	await create_timer(.15).timeout
	await shot("hand-dorsal-detail")
	game.right_pivot.rotation.y = PI/2
	await create_timer(.15).timeout
	await shot("hand-side-profile")
	var skeleton := game.hand_meshes[1].get_node(game.hand_meshes[1].skeleton) as Skeleton3D
	var thumb_bone: int = skeleton.find_bone("ThumbDistal")
	var original_pose: Quaternion = skeleton.get_bone_pose_rotation(thumb_bone)
	skeleton.set_bone_pose_rotation(thumb_bone,original_pose*Quaternion(Vector3.RIGHT,.20))
	await create_timer(.15).timeout
	await shot("thumb-flex-attached-nail")
	skeleton.set_bone_pose_rotation(thumb_bone,original_pose)
	game.right_pivot.rotation.y = PI
	await create_timer(.15).timeout
	await shot("hand-palmar-detail")
	game.hands.scale = Vector3.ONE
	game.left_pivot.show()
	game.brain.held = true
	game.clap_age = 1
	game.animate_hands(0)
	await create_timer(.15).timeout
	await shot("hands-collision-contact")
	game.hands.scale = Vector3.ONE*1.75
	await create_timer(.15).timeout
	await shot("hands-contact-detail")
	game.hands.scale = Vector3.ONE
	game.hud.show()
	game.set_process(true)
	game._enter_title()
	await create_timer(.3).timeout
	await shot("title-wrist-hands")
	game.start_game()
	await create_timer(.6).timeout
	await shot("menu-wrist-release")
	await create_timer(1.6).timeout
	await shot("gameplay-wrist-hands")
	game.queue_free()
	game = null
	await process_frame
	await process_frame
	OS.delay_msec(60)
	call_deferred("quit")
