extends RefCounted
## The same connected mesh has a ready pose and a closed pose. Phalanges stay
## straight; translating the MCP bones carries their descendants and nails.
const CLOSED_OFFSET := Vector3(0,-.0145*.72,0)
const DIGITS: Array[String] = ["Index","Middle","Ring","Pinky"]
var joints: Array[Dictionary] = []

func setup(meshes: Array[MeshInstance3D]) -> void:
	for mesh in meshes:
		var skeleton := mesh.get_node(mesh.skeleton) as Skeleton3D
		var names: Array[String] = ["IndexProximal","MiddleProximal","RingProximal","PinkyProximal","ThumbProximal","ThumbDistal"]
		for i in range(names.size()):
			var bone: int = skeleton.find_bone(names[i])
			var parent: int = skeleton.get_bone_parent(bone)
			var unit: Vector3 = skeleton.get_bone_global_rest(parent).basis.inverse()*Vector3(0,-1.0/1.32,0)
			joints.append({"skeleton":skeleton,"bone":bone,"pair":i,"ready":skeleton.get_bone_pose_position(bone),"unit":unit,"offset":unit*.014})

func apply(amount: float) -> void:
	for joint in joints:
		joint.skeleton.set_bone_pose_position(joint.bone,joint.ready)

func apply_contacts(distances: PackedFloat32Array) -> void:
	for joint in joints:
		var distance: float = distances[joint.pair]
		if joint.pair==5: distance-=distances[4]
		joint.skeleton.set_bone_pose_position(joint.bone,joint.ready+joint.unit*distance)

static func finger_weight(mesh: MeshInstance3D, bones: PackedInt32Array, weights: PackedFloat32Array, vertex: int, stride: int) -> float:
	var skeleton := mesh.get_node(mesh.skeleton) as Skeleton3D
	var total: float = 0.0
	for i in range(stride):
		var index: int = vertex*stride+i
		if weights[index]<=0: continue
		var bind: int = bones[index]
		var name: String = str(mesh.skin.get_bind_name(bind))
		if name.is_empty(): name = skeleton.get_bone_name(mesh.skin.get_bind_bone(bind))
		for digit in DIGITS:
			if name.begins_with(digit):
				total += weights[index]
				break
	return total
