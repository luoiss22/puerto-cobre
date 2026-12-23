class_name WeaponArmPose
extends SkeletonModifier3D
## Cómo sostiene el arma el personaje.
## Apuntando a pie: pistola con las dos manos al frente; subfusil, escopeta y rifle al hombro
## con la mano izquierda bajo el cañón. Sin apuntar: armas largas en guardia baja con las dos
## manos y la pistola a un costado. En el coche: brazo derecho fuera de la ventana.
## Cada brazo se resuelve como una cadena de dos huesos, igual que las manos en el volante.

const LONG_GUNS := ["subfusil", "escopeta", "rifle"]
## Distancia de la mano derecha a la izquierda a lo largo del cañón, en metros
const SUPPORT := {"pistola": 0.0, "subfusil": 0.24, "escopeta": 0.4, "rifle": 0.38}

var aiming: bool = false
var target_position: Vector3
## Arma que lleva en la mano; con "punos" no se toca la pose
var weapon := "punos"
## Nadando el arma va guardada y los brazos quedan libres
var guardada := false
## En el coche se dispara con un solo brazo por la ventana
var in_vehicle := false
## Hacia afuera por la ventana del conductor, en el mundo. Al frente y hacia ese lado se
## dispara con la mano de ese lado por la ventana; hacia el otro lado, con la otra mano
var vehicle_left := Vector3.LEFT
## Mano que sostiene el arma: "R" a pie, "L" o "R" en el coche
var hand := "R"
## Frente del cuerpo en el mundo, para la guardia baja
var body_forward := Vector3.FORWARD
var _arms := {}
var _blend := 0.0
var _low := 0.0


static func attach(model: Node3D) -> WeaponArmPose:
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return null
	var skeleton := skeletons[0] as Skeleton3D
	var modifier := WeaponArmPose.new()
	modifier.process_mode = Node.PROCESS_MODE_PAUSABLE
	skeleton.add_child(modifier)
	return modifier


## True cuando el brazo derecho lo controla esta pose (el volante lo debe soltar)
func holds_right_arm() -> bool:
	if in_vehicle:
		return _blend > 0.0 and hand == "R"
	return _blend > 0.0 or _low > 0.0


func holds_left_arm() -> bool:
	return in_vehicle and _blend > 0.0 and hand == "L"


func _process_modification() -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	if _arms.is_empty():
		for side in ["L", "R"]:
			var upper := skeleton.find_bone("UpperArm." + side)
			var lower := skeleton.find_bone("LowerArm." + side)
			var hand := skeleton.find_bone("MiddleHand." + side)
			if upper < 0 or lower < 0 or hand < 0:
				return
			_arms[side] = [upper, lower, hand]
	var delta := get_process_delta_time()
	var armed := weapon != "punos" and not guardada
	_blend = move_toward(_blend, 1.0 if aiming and armed else 0.0, delta * 9.0)
	_low = move_toward(_low, 1.0 if armed and not aiming and not in_vehicle else 0.0, delta * 6.0)
	if _blend <= 0.0 and _low <= 0.0:
		return
	# Todo se calcula en el espacio del esqueleto; las medidas en metros se escalan
	var to_local := skeleton.global_transform.affine_inverse()
	var meters := 1.0 / maxf(skeleton.global_basis.get_scale().x, 0.0001)
	var up := (to_local.basis * Vector3.UP).normalized()
	var forward := (to_local.basis * body_forward).normalized()
	var right_shoulder := skeleton.get_bone_global_pose(_arms["R"][0]).origin
	var left_shoulder := skeleton.get_bone_global_pose(_arms["L"][0]).origin
	var chest := (right_shoulder + left_shoulder) * 0.5
	var aim := (to_local * target_position - chest).normalized()
	if aim.is_zero_approx():
		aim = forward
	var long_gun := weapon in LONG_GUNS
	if _low > _blend:
		# Guardia baja: el cañón mira al frente y hacia el suelo
		var side_axis := forward.cross(up).normalized()
		aim = forward.rotated(side_axis, -0.62 if long_gun else -1.05)
	var weight := maxf(_blend, _low)
	var right := aim.cross(up).normalized()
	if right.is_zero_approx():
		right = forward.cross(up).normalized()
	var down := -up
	if in_vehicle:
		var window := (to_local.basis * vehicle_left).normalized()
		# La mano del lado de la ventana; se compara con la dirección del hombro izquierdo
		var window_hand := "L" if (left_shoulder - right_shoulder).dot(window) > 0.0 else "R"
		var other_hand := "R" if window_hand == "L" else "L"
		var lean := aim.dot(window)
		# Margen para no cambiar de mano a cada rato al apuntar casi al frente
		if hand != window_hand and lean > -0.15:
			hand = window_hand
		elif hand == window_hand and lean < -0.35:
			hand = other_hand
		var shoulder := left_shoulder if hand == "L" else right_shoulder
		var outward := window if hand == window_hand else -window
		var grip := shoulder + aim * 0.56 * meters
		if hand == window_hand:
			# El brazo sale por la ventana y desde ahí la pistola apunta al blanco
			grip = shoulder + (window * 0.5 + aim * 0.16 + up * 0.08) * meters
		_solve(skeleton, _arms[hand], grip, (outward + down) * meters, aim, up, weight)
		return
	hand = "R"
	var grip: Vector3
	if long_gun:
		# La culata va al hombro derecho; la mano derecha queda en la empuñadura
		grip = right_shoulder + (aim * 0.27 + down * 0.02 - right * 0.07) * meters
	elif _low > _blend:
		grip = right_shoulder + (down * 0.5 + aim * 0.12 + right * 0.06) * meters
	else:
		grip = chest + (aim * 0.5 + down * 0.01 + right * 0.02) * meters
	var right_pole := (right * 0.8 + down) * meters
	_solve(skeleton, _arms["R"], grip, right_pole, aim, up, weight)
	var two_hands := not in_vehicle and (long_gun or _low <= _blend)
	if two_hands:
		var support: Vector3
		if long_gun:
			support = grip + (aim * SUPPORT[weapon] - right * 0.02 + down * 0.03) * meters
		else:
			# La mano izquierda envuelve a la derecha
			support = grip + (-right * 0.055 - aim * 0.02 + down * 0.015) * meters
		_solve(skeleton, _arms["L"], support, (-right * 0.8 + down) * meters, aim, up, weight)


func _solve(skeleton: Skeleton3D, arm: Array, target: Vector3, pole: Vector3, aim: Vector3, up: Vector3, weight: float) -> void:
	var upper: int = arm[0]
	var lower: int = arm[1]
	var hand: int = arm[2]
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
		bend = -up
	var elbow := shoulder + axis * along + bend * height
	_aim_bone(skeleton, upper, upper_pose, elbow, weight)
	lower_pose = skeleton.get_bone_global_pose(lower)
	_aim_bone(skeleton, lower, lower_pose, shoulder + axis * d, weight)
	# La malla del arma usa -Z como cañón y +Y hacia arriba
	hand_pose = skeleton.get_bone_global_pose(hand)
	var look_up := up if absf(aim.dot(up)) < 0.98 else aim.cross(Vector3.RIGHT).normalized()
	var goal := Basis.looking_at(aim, look_up).get_rotation_quaternion()
	var current := hand_pose.basis.orthonormalized().get_rotation_quaternion()
	hand_pose.basis = Basis(current.slerp(goal, weight)).scaled(hand_pose.basis.get_scale())
	skeleton.set_bone_global_pose(hand, hand_pose)


func _aim_bone(skeleton: Skeleton3D, bone: int, pose: Transform3D, point: Vector3, weight: float) -> void:
	var direction := (point - pose.origin).normalized()
	if direction.is_zero_approx():
		return
	# Los huesos de estos modelos se extienden por su eje local +Y
	var current := pose.basis.orthonormalized().get_rotation_quaternion()
	var turn := Quaternion(pose.basis.y.normalized(), direction)
	pose.basis = Basis(current.slerp(turn * current, weight)).scaled(pose.basis.get_scale())
	skeleton.set_bone_global_pose(bone, pose)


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
