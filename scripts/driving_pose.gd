class_name DrivingPose
extends SkeletonModifier3D
## Manos al volante mientras el personaje va sentado en un coche.
## Cada brazo se resuelve como una cadena de dos huesos con el codo hacia abajo y afuera.

const GRIP_RADIUS := 0.17
## Centro del volante en el mundo y la orientación del coche (adelante es -Z)
var wheel := Vector3.ZERO
var wheel_basis := Basis.IDENTITY

var holding: bool = false
## Brazo libre para apuntar desde el coche
var free_right: bool = false
var free_left: bool = false
## Giro del volante en radianes, mueve las manos sobre el aro
var steer: float = 0.0
var _arms: Array = []
var _blend: float = 0.0


static func attach(model: Node3D) -> DrivingPose:
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return null
	var skeleton := skeletons[0] as Skeleton3D
	var modifier := DrivingPose.new()
	skeleton.add_child(modifier)
	return modifier


func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	_blend = move_toward(_blend, 1.0 if holding else 0.0, get_process_delta_time() * 6.0)
	if _blend <= 0.0:
		return
	if _arms.is_empty():
		for side in ["L", "R"]:
			var upper := skeleton.find_bone("UpperArm." + side)
			var lower := skeleton.find_bone("LowerArm." + side)
			var hand := skeleton.find_bone("MiddleHand." + side)
			if upper >= 0 and lower >= 0 and hand >= 0:
				_arms.append([side, upper, lower, hand])
	var to_skeleton := skeleton.global_transform.affine_inverse()
	for arm: Array in _arms:
		var side: String = arm[0]
		if (side == "R" and free_right) or (side == "L" and free_left):
			continue
		# Cada mano en el aro, a "las diez y diez", girando con el volante
		var angle := (-1.0 if side == "L" else 1.0) * 1.15 + steer
		var grip := wheel + wheel_basis * (Vector3(sin(angle), cos(angle), 0.0) * GRIP_RADIUS)
		var pole := wheel_basis * Vector3(-0.35 if side == "L" else 0.35, -1.0, 0.25)
		_solve(skeleton, arm[1], arm[2], arm[3], to_skeleton * grip, to_skeleton.basis * pole)


func _solve(skeleton: Skeleton3D, upper: int, lower: int, hand: int, target: Vector3, pole: Vector3) -> void:
	var upper_pose := skeleton.get_bone_global_pose(upper)
	var lower_pose := skeleton.get_bone_global_pose(lower)
	var hand_pose := skeleton.get_bone_global_pose(hand)
	var shoulder := upper_pose.origin
	var a := shoulder.distance_to(lower_pose.origin)
	var b := lower_pose.origin.distance_to(hand_pose.origin)
	var to_target := target - shoulder
	var d := clampf(to_target.length(), absf(a - b) + 0.01, a + b - 0.001)
	var axis := to_target.normalized()
	# Ley de cosenos: distancia del hombro al pie de la perpendicular del codo
	var along := (a * a - b * b + d * d) / (2.0 * d)
	var height := sqrt(maxf(0.0, a * a - along * along))
	var bend := (pole - axis * pole.dot(axis)).normalized()
	if bend.is_zero_approx():
		bend = Vector3.DOWN
	var elbow := shoulder + axis * along + bend * height
	var hand_target := shoulder + axis * d
	_aim(skeleton, upper, upper_pose, elbow)
	lower_pose = skeleton.get_bone_global_pose(lower)
	_aim(skeleton, lower, lower_pose, hand_target)


func _aim(skeleton: Skeleton3D, bone: int, pose: Transform3D, point: Vector3) -> void:
	var direction := (point - pose.origin).normalized()
	if direction.is_zero_approx():
		return
	# Los huesos de estos modelos se extienden por su eje local +Y
	var current := pose.basis.orthonormalized().get_rotation_quaternion()
	var turn := Quaternion(pose.basis.y.normalized(), direction)
	pose.basis = Basis(current.slerp(turn * current, _blend)).scaled(pose.basis.get_scale())
	skeleton.set_bone_global_pose(bone, pose)
