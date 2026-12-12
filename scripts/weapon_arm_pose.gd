class_name WeaponArmPose
extends SkeletonModifier3D

var aiming: bool = false
var target_position: Vector3
var _upper: int = -1
var _lower: int = -1
var _hand: int = -1
var _blend: float = 0.0


static func attach(model: Node3D) -> WeaponArmPose:
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return null
	var skeleton := skeletons[0] as Skeleton3D
	var modifier := WeaponArmPose.new()
	modifier.process_mode = Node.PROCESS_MODE_PAUSABLE
	skeleton.add_child(modifier)
	return modifier


func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	if _upper < 0:
		_upper = skeleton.find_bone("UpperArm.R")
		_lower = skeleton.find_bone("LowerArm.R")
		_hand = skeleton.find_bone("MiddleHand.R")
	if _upper < 0 or _lower < 0 or _hand < 0:
		return
	_blend = move_toward(_blend, 1.0 if aiming else 0.0, get_process_delta_time() * 10.0)
	if _blend <= 0.0:
		return
	var local_target := skeleton.to_local(target_position)
	var local_up := (skeleton.global_basis.inverse() * Vector3.UP).normalized()
	# Los huesos de estos modelos se extienden por su eje local +Y
	for bone in [_upper, _lower]:
		var pose := skeleton.get_bone_global_pose(bone)
		var direction := (local_target - pose.origin).normalized()
		if direction.is_zero_approx():
			continue
		if bone == _upper:
			direction = (direction - local_up * 0.12).normalized()
		var current := pose.basis.orthonormalized().get_rotation_quaternion()
		var turn := Quaternion(pose.basis.y.normalized(), direction)
		pose.basis = Basis(current.slerp(turn * current, _blend)).scaled(pose.basis.get_scale())
		skeleton.set_bone_global_pose(bone, pose)
	# La malla usa -Z como dirección del cañón, con +Y hacia arriba
	var hand_pose := skeleton.get_bone_global_pose(_hand)
	var direction := local_target - hand_pose.origin
	if not direction.is_zero_approx():
		var up := local_up
		if absf(direction.normalized().dot(up)) > 0.98:
			up = (skeleton.global_basis.inverse() * Vector3.RIGHT).normalized()
		var goal := Basis.looking_at(direction, up).get_rotation_quaternion()
		var current := hand_pose.basis.orthonormalized().get_rotation_quaternion()
		hand_pose.basis = Basis(current.slerp(goal, _blend)).scaled(hand_pose.basis.get_scale())
		skeleton.set_bone_global_pose(_hand, hand_pose)


static func make_weapon(id: String) -> Node3D:
	var model := Node3D.new()
	model.name = "Arma_" + id
	if id == "punos":
		return model
	var barrel_length := 0.25
	match id:
		"subfusil": barrel_length = 0.44
		"escopeta": barrel_length = 0.85
		"rifle": barrel_length = 0.72
	_box(model, Vector3(0.09, 0.1, barrel_length), Vector3(0.0, 0.02, -barrel_length * 0.45), Color("24272b"))
	_box(model, Vector3(0.08, 0.2, 0.1), Vector3(0.0, -0.1, 0.03), Color("35363a"))
	if id == "subfusil" or id == "rifle":
		_box(model, Vector3(0.07, 0.24, 0.1), Vector3(0.0, -0.12, -0.18), Color("17191c"))
	if id == "escopeta":
		_box(model, Vector3(0.12, 0.09, 0.22), Vector3(0.0, -0.04, -0.38), Color("65462e"))
		_box(model, Vector3(0.08, 0.07, 0.65), Vector3(0.0, -0.07, -0.3), Color("303034"))
	if id == "rifle":
		_box(model, Vector3(0.1, 0.17, 0.26), Vector3(0.0, 0.0, 0.16), Color("3b4338"))
		_box(model, Vector3(0.04, 0.06, 0.12), Vector3(0.0, 0.09, -0.25), Color("15171a"))
	return model


static func _box(parent: Node3D, size: Vector3, offset: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = offset
	parent.add_child(instance)
