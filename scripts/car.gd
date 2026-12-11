class_name DriveableCar
extends CharacterBody3D

@export var forward_speed: float = 29.0
@export var reverse_speed: float = 9.0
@export var acceleration: float = 17.0

var driver_active: bool = false
var signed_speed: float = 0.0

@onready var visual: Node3D = $Visual
@onready var front_left: Node3D = $Visual/Model/CobreGT/FrontLeft
@onready var front_right: Node3D = $Visual/Model/CobreGT/FrontRight
@onready var wheel_meshes: Array[MeshInstance3D] = [
	$Visual/Model/CobreGT/FrontLeft/WheelFrontLeft, $Visual/Model/CobreGT/FrontRight/WheelFrontRight,
	$Visual/Model/CobreGT/BackLeft/WheelBackLeft, $Visual/Model/CobreGT/BackRight/WheelBackRight,
]


func _physics_process(delta: float) -> void:
	var throttle := Input.get_axis("move_back", "move_forward") if driver_active else 0.0
	var steer := Input.get_axis("move_right", "move_left") if driver_active else 0.0
	var handbrake := driver_active and Input.is_action_pressed("jump_brake")
	var forward := -global_basis.z
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	signed_speed = horizontal.dot(forward)
	if not is_zero_approx(throttle):
		var changing_direction := throttle * signed_speed < -0.5
		var force := 34.0 if changing_direction else acceleration
		signed_speed += throttle * force * delta
	else:
		signed_speed = move_toward(signed_speed, 0.0, 3.5 * delta)
	var maximum := forward_speed * (1.16 if Input.is_action_pressed("sprint") and driver_active else 1.0)
	signed_speed = clampf(signed_speed, -reverse_speed, maximum)
	if handbrake:
		signed_speed = move_toward(signed_speed, 0.0, 24.0 * delta)
	var turning := clampf(absf(signed_speed) / 5.0, 0.0, 1.0)
	var steering_rate := lerpf(1.8, 1.05, clampf(absf(signed_speed) / forward_speed, 0.0, 1.0))
	rotate_y(steer * turning * steering_rate * signf(signed_speed) * delta)
	forward = -global_basis.z
	var lateral := horizontal - forward * horizontal.dot(forward)
	lateral *= exp(-(2.0 if handbrake else 10.0) * delta)
	horizontal = forward * signed_speed + lateral
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	velocity.y = -0.5 if is_on_floor() else velocity.y - 22.0 * delta
	move_and_slide()
	signed_speed = Vector3(velocity.x, 0.0, velocity.z).dot(-global_basis.z)
	front_left.rotation.y = steer * 0.4
	front_right.rotation.y = steer * 0.4
	for tire in wheel_meshes:
		tire.rotate_object_local(Vector3.RIGHT, signed_speed * delta / 0.33)
	visual.rotation.z = lerpf(visual.rotation.z, -steer * signed_speed * 0.0018, 1.0 - exp(-6.0 * delta))


func park() -> void:
	driver_active = false
	velocity = Vector3.ZERO
	signed_speed = 0.0


func reset_at(spawn: Transform3D) -> void:
	global_transform = spawn
	velocity = Vector3.ZERO
	signed_speed = 0.0
	visual.rotation = Vector3.ZERO
