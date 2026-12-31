extends RefCounted
static func prepare(tree: SceneTree) -> void:
	# --script custom SceneTree runners do not initialize project autoloads.
	if tree.root.get_node_or_null("SceneTransition")==null:
		var transition: Node=load("res://scenes/SceneTransition.tscn").instantiate()
		transition.name="SceneTransition"
		tree.root.add_child(transition)
