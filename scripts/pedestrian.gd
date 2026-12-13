class_name Pedestrian
extends CharacterBody3D

const MODEL: PackedScene = preload("res://assets/models/pedestrian.glb")
const MATERIAL: ShaderMaterial = preload("res://assets/models/pedestrian_material.tres")
const JACKET_COLORS: Array[Color] = [Color("364e4a"), Color("735347"), Color("414c65"), Color("586448"), Color("554b60"), Color("2e343b")]
const SHIRT_COLORS: Array[Color] = [Color("c7bc9b"), Color("b2b6b1"), Color("a58e79"), Color("77908e")]

static var danger: DriveableCar

var route: PackedVector3Array
var start_segment: int = 0
var start_fraction: float = 0.0
var outfit: int = 0
var _target_index: int = 0
var _speed: float = 1.4
var _flee_time: float = 0.0
var _flee_direction: Vector3
var _animator: AnimationPlayer
var _walk_clip: StringName
var _run_clip: StringName


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	collision_layer = 4
	collision_mask = 3
	var shape := CapsuleShape3D.new()
	shape.height = 1.95
	shape.radius = 0.3
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.975
	add_child(collider)
	var model := MODEL.instantiate() as Node3D
	add_child(model)
	_apply_outfit(model)
	var animator := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_animator = animator
	animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	for clip in animator.get_animation_list():
		if String(clip).ends_with("Man_Walk"):
			_walk_clip = clip
		elif String(clip).ends_with("Man_Run"):
			_run_clip = clip
	for clip in [_walk_clip, _run_clip]:
		if clip != &"":
			animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	animator.play(_walk_clip)
	_speed = 1.1 + float(outfit % 4) * 0.16
	animator.speed_scale = _speed / 1.4
	var visibility := VisibleOnScreenNotifier3D.new()
	visibility.aabb = AABB(Vector3(-0.6, 0.0, -0.6), Vector3(1.2, 2.2, 1.2))
	visibility.screen_entered.connect(func(): animator.active = true)
	visibility.screen_exited.connect(func(): animator.active = false)
	add_child(visibility)
	_target_index = (start_segment + 1) % route.size()
	global_position = route[start_segment].lerp(route[_target_index], start_fraction)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if _flee_time > 0.0:
		_flee_time -= delta
		if _flee_time <= 0.0:
			_set_running(false)
		else:
			_move(_flee_direction, 4.6, delta)
			return
	if _check_danger():
		return
	var offset := route[_target_index] - global_position
	offset.y = 0.0
	if offset.length() < 0.6:
		_target_index = (_target_index + 1) % route.size()
		return
	_move(offset.normalized(), _speed, delta)


func _check_danger() -> bool:
	if not is_instance_valid(danger):
		return false
	var car_velocity := Vector3(danger.velocity.x, 0.0, danger.velocity.z)
	var car_speed := car_velocity.length()
	if car_speed < 4.0:
		return false
	var relative := global_position - danger.global_position
	relative.y = 0.0
	var reach := 6.0 + car_speed * 0.6
	if relative.length_squared() > reach * reach:
		return false
	var heading := car_velocity / car_speed
	var ahead := relative.dot(heading)
	if ahead < 0.0:
		return false
	var lateral := relative - heading * ahead
	if lateral.length() > 3.2:
		return false
	var side := heading.cross(Vector3.UP)
	if lateral.dot(side) < 0.0 or (lateral.length() < 0.3 and outfit % 2 == 1):
		side = -side
	_flee_direction = side
	_flee_time = 1.3
	_set_running(true)
	return true


func _set_running(running: bool) -> void:
	if _run_clip != &"":
		_animator.play(_run_clip if running else _walk_clip, 0.15)
		_animator.speed_scale = 1.0 if running else _speed / 1.4
	else:
		_animator.speed_scale = 3.0 if running else _speed / 1.4


func _move(direction: Vector3, speed: float, delta: float) -> void:
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	velocity.y = -0.5 if is_on_floor() else velocity.y - 18.0 * delta
	rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 1.0 - exp(-8.0 * delta))
	move_and_slide()


func _apply_outfit(model: Node3D) -> void:
	for instance: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		instance.material_override = MATERIAL
		instance.set_instance_shader_parameter("jacket_color", JACKET_COLORS[outfit % JACKET_COLORS.size()])
		instance.set_instance_shader_parameter("shirt_color", SHIRT_COLORS[outfit % SHIRT_COLORS.size()])
		instance.set_instance_shader_parameter("pants_color", Color("343e4c") if outfit % 2 == 0 else Color("514c41"))
