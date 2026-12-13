class_name FollowCameraRig
extends Node3D

var _target: Node3D
var _driving: bool = false
var _yaw: float = 0.0
var _pitch: float = -0.28
var _look_delay: float = 0.0

@onready var arm: SpringArm3D = $SpringArm3D
@onready var camera: Camera3D = $SpringArm3D/Camera3D


func follow(target: Node3D, driving: bool) -> void:
	_target = target
	_driving = driving
	arm.clear_excluded_objects()
	if target is PhysicsBody3D:
		arm.add_excluded_object(target.get_rid())
	if driving:
		_yaw = target.global_rotation.y
		_pitch = -0.24
	_look_delay = 0.0
	snap_to_target()


func snap_to_target() -> void:
	global_position = _target.global_position + Vector3.UP * (1.5 if _driving else 1.45)
	rotation = Vector3(_pitch, _yaw, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw -= event.relative.x * 0.003
		_pitch = clampf(_pitch - event.relative.y * 0.003, -0.95, 0.15)
		_look_delay = 2.5


func _process(delta: float) -> void:
	if not is_instance_valid(_target):
		return
	_look_delay = maxf(0.0, _look_delay - delta)
	var target_transform := _target.get_global_transform_interpolated()
	if _driving and _look_delay <= 0.0:
		var follow_rate := 1.0 - exp(-2.5 * delta)
		_yaw = lerp_angle(_yaw, target_transform.basis.get_euler().y, follow_rate)
		_pitch = lerpf(_pitch, -0.24, follow_rate)
	global_position = target_transform.origin + Vector3.UP * (1.5 if _driving else 1.45)
	rotation = Vector3(_pitch, _yaw, 0.0)
	arm.spring_length = lerpf(arm.spring_length, 8.5 if _driving else 5.5, 1.0 - exp(-4.0 * delta))
	var target_fov := 68.0
	if _target is DriveableCar:
		target_fov += minf(absf(_target.signed_speed) * 0.35, 11.0)
	camera.fov = lerpf(camera.fov, target_fov, 1.0 - exp(-3.0 * delta))
