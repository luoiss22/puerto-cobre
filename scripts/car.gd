class_name DriveableCar
extends CharacterBody3D

@export var definition: VehicleDefinition
@export var traffic_route: PackedVector3Array
@export var route_start_index: int = 0

var _driver_active: bool = false
var signed_speed: float = 0.0
var _steer: float = 0.0
var _pitch: float = 0.0
var _spawn: Transform3D
var _initial_route: PackedVector3Array
var _route_index: int = 0
var _obstacle_query := PhysicsRayQueryParameters3D.new()
var front_left: Node3D
var front_right: Node3D
var wheel_meshes: Array[MeshInstance3D] = []

@onready var visual: Node3D = $Visual


func _ready() -> void:
	var model := definition.model.instantiate() as Node3D
	model.name = "Model"
	visual.add_child(model)
	front_left = model.find_child("FrontLeft", true, false)
	front_right = model.find_child("FrontRight", true, false)
	for wheel_name in ["WheelFrontLeft", "WheelFrontRight", "WheelBackLeft", "WheelBackRight"]:
		wheel_meshes.append(model.find_child(wheel_name, true, false))
	var shape := BoxShape3D.new()
	shape.size = definition.collision_size
	$CollisionShape3D.shape = shape
	$CollisionShape3D.position.y = shape.size.y * 0.5
	_spawn = global_transform
	_initial_route = traffic_route.duplicate()
	_route_index = route_start_index
	reset_physics_interpolation()
	_obstacle_query.exclude = [get_rid()]
	_obstacle_query.collision_mask = 7
	add_to_group("driveable_cars")


func _physics_process(delta: float) -> void:
	var throttle := 0.0
	var steer := 0.0
	if _driver_active:
		throttle = Input.get_axis("move_back", "move_forward")
		steer = Input.get_axis("move_right", "move_left")
	elif not traffic_route.is_empty():
		var controls := _traffic_controls()
		steer = controls.x
		throttle = controls.y
	var steer_rate := 7.0 if absf(steer) < absf(_steer) or steer * _steer < 0.0 else 3.5
	_steer = move_toward(_steer, steer, steer_rate * delta)
	var handbrake := _driver_active and Input.is_action_pressed("jump_brake")
	var forward := -global_basis.z
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	signed_speed = horizontal.dot(forward)
	var previous_speed := signed_speed
	var maximum := definition.top_speed * (1.16 if Input.is_action_pressed("sprint") and _driver_active else 1.0)
	if not is_zero_approx(throttle):
		var changing_direction := throttle * signed_speed < -0.5
		var force := 34.0 if changing_direction else definition.acceleration
		if not changing_direction:
			var ratio := clampf(absf(signed_speed) / maximum, 0.0, 1.0)
			force *= 1.0 - 0.55 * ratio * ratio
		signed_speed += throttle * force * delta
	else:
		signed_speed = move_toward(signed_speed, 0.0, (3.5 + absf(signed_speed) * 0.08) * delta)
	signed_speed = clampf(signed_speed, -9.0, maximum)
	if handbrake:
		signed_speed = move_toward(signed_speed, 0.0, 24.0 * delta)
	var turning := clampf(absf(signed_speed) / 5.0, 0.0, 1.0)
	var steering_rate := lerpf(1.8, 1.05, clampf(absf(signed_speed) / definition.top_speed, 0.0, 1.0))
	if handbrake and absf(signed_speed) > 6.0:
		steering_rate *= 1.45
	rotate_y(_steer * turning * steering_rate * signf(signed_speed) * delta)
	forward = -global_basis.z
	var lateral := horizontal - forward * horizontal.dot(forward)
	lateral *= exp(-(2.0 if handbrake else 10.0) * delta)
	horizontal = forward * signed_speed + lateral
	velocity.x = horizontal.x
	velocity.z = horizontal.z
	velocity.y = -0.5 if is_on_floor() else velocity.y - 22.0 * delta
	move_and_slide()
	signed_speed = Vector3(velocity.x, 0.0, velocity.z).dot(-global_basis.z)
	front_left.rotation.y = _steer * 0.4
	front_right.rotation.y = _steer * 0.4
	for tire in wheel_meshes:
		tire.rotate_object_local(Vector3.RIGHT, signed_speed * delta / definition.wheel_radius)
	var weight := 1.0 - exp(-6.0 * delta)
	var acceleration_now := (signed_speed - previous_speed) / delta
	_pitch = lerpf(_pitch, clampf(acceleration_now * 0.0025, -0.035, 0.035), weight)
	visual.rotation.x = _pitch
	visual.rotation.z = lerpf(visual.rotation.z, -_steer * signed_speed * 0.0018, weight)
	if global_position.y < -10.0:
		recover()


func _traffic_controls() -> Vector2:
	var offset := traffic_route[_route_index] - global_position
	offset.y = 0.0
	if offset.length() < 5.0:
		_route_index = (_route_index + 1) % traffic_route.size()
		offset = traffic_route[_route_index] - global_position
		offset.y = 0.0
	var forward := -global_basis.z
	var heading := forward.signed_angle_to(offset.normalized(), Vector3.UP)
	var target_speed := 6.0 if absf(heading) > 0.55 else 10.0
	_obstacle_query.from = global_position + Vector3.UP * 0.7 + forward * (definition.collision_size.z * 0.5 + 0.2)
	_obstacle_query.to = _obstacle_query.from + forward * maxf(4.0, absf(signed_speed) * 0.8)
	if not get_world_3d().direct_space_state.intersect_ray(_obstacle_query).is_empty():
		target_speed = 0.0
	var throttle := 1.0 if signed_speed < target_speed - 0.5 else 0.0
	if signed_speed > target_speed + 1.5:
		throttle = -1.0
	return Vector2(clampf(heading * 1.8, -1.0, 1.0), throttle)


func take_control() -> void:
	_driver_active = true
	traffic_route.clear()


func park() -> void:
	_driver_active = false
	velocity = Vector3.ZERO
	signed_speed = 0.0
	_steer = 0.0


func recover() -> void:
	global_transform = _spawn
	velocity = Vector3.ZERO
	signed_speed = 0.0
	_steer = 0.0
	_pitch = 0.0
	visual.rotation = Vector3.ZERO
	_route_index = route_start_index
	reset_physics_interpolation()


func restart() -> void:
	park()
	traffic_route = _initial_route.duplicate()
	recover()
