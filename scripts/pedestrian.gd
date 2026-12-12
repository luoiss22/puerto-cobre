class_name Pedestrian
extends CharacterBody3D

const MODEL: PackedScene = preload("res://assets/models/pedestrian.glb")
const MATERIAL: ShaderMaterial = preload("res://assets/models/pedestrian_material.tres")
const JACKET_COLORS: Array[Color] = [Color("364e4a"), Color("735347"), Color("414c65"), Color("586448"), Color("554b60"), Color("2e343b")]
const SHIRT_COLORS: Array[Color] = [Color("c7bc9b"), Color("b2b6b1"), Color("a58e79"), Color("77908e")]

var route: PackedVector3Array
var start_segment: int = 0
var start_fraction: float = 0.0
var outfit: int = 0
var _target_index: int = 0
var _speed: float = 1.4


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
	animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	for clip in animator.get_animation_list():
		if String(clip).ends_with("Man_Walk"):
			animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
			animator.play(clip)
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
	var offset := route[_target_index] - global_position
	offset.y = 0.0
	if offset.length() < 0.6:
		_target_index = (_target_index + 1) % route.size()
		return
	var direction := offset.normalized()
	velocity.x = direction.x * _speed
	velocity.z = direction.z * _speed
	velocity.y = -0.5 if is_on_floor() else velocity.y - 18.0 * delta
	rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 1.0 - exp(-8.0 * delta))
	move_and_slide()


func _apply_outfit(model: Node3D) -> void:
	for instance: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		instance.material_override = MATERIAL
		instance.set_instance_shader_parameter("jacket_color", JACKET_COLORS[outfit % JACKET_COLORS.size()])
		instance.set_instance_shader_parameter("shirt_color", SHIRT_COLORS[outfit % SHIRT_COLORS.size()])
		instance.set_instance_shader_parameter("pants_color", Color("343e4c") if outfit % 2 == 0 else Color("514c41"))
