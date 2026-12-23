class_name FollowCameraRig
extends Node3D

var aiming: bool = false
var zoom_enabled := false
var _zoom := 0.0
var lock_target: Node3D
var _target: Node3D
var _driving: bool = false
var _rear_view := false
var _yaw: float = 0.48
var _pitch: float = -0.07
var _look_delay: float = 0.0
var _view_distance := 4.0
var _focus_height := 1.3
var _desired_distance := 4.0
var _desired_shoulder := 0.0
var _view_query := PhysicsShapeQueryParameters3D.new()
var _camera_mode := 1
var _look_used := false
var _centering := false
var _center_heading := 0.0
var _move_axis := Vector2.ZERO
var _move_yaw := 0.0
var _impact := 0.0
## De 0 a 1: cuánto se ha sumergido la cámara con el buzo
var _bajo := 0.0
var _impact_time := 0.0
## Punto que la cámara voltea a ver sola y cuánto falta para soltarlo
var _watch := Vector3.ZERO
var _watch_time := 0.0

const Controles := preload("res://scripts/controles.gd")
const FOOT_DISTANCES := [3.2, 4.8, 6.5]
const CAR_DISTANCES := [6.5, 8.5, 11.0]
const HELI_DISTANCES := [12.0, 15.0, 19.0]
## Más allá de este ángulo entre la cámara y el avance (caminar hacia la cámara) no se sigue
const FOLLOW_MAX_ANGLE := 2.3
## Segundos que la cámara respeta lo que moviste con el ratón antes de volver a seguir
const MOUSE_HOLD_FOOT := 1.4

@onready var arm: Node3D = $SpringArm3D
@onready var camera: Camera3D = $SpringArm3D/Camera3D


var _ignored: PhysicsBody3D


func _ready() -> void:
	Eventos.impacto.connect(_on_impact)


func _on_impact(intensity: float) -> void:
	_impact = maxf(_impact, intensity)
	_impact_time = 0.0


func follow(target: Node3D, driving: bool) -> void:
	_target = target
	_driving = driving
	_focus_height = maxf(1.7, target.definition.collision_size.y + 0.4) if target is DriveableCar else 1.6 if target is FlyableHelicopter else 1.3
	var clearance_shape := SphereShape3D.new()
	clearance_shape.radius = 0.22
	_view_query.shape = clearance_shape
	_view_query.collision_mask = 3
	_view_query.margin = 0.02
	_ignored = null
	_refresh_exclude()
	snap_to_target()


## Deja que la cámara atraviese otro cuerpo mientras el personaje sube o baja de un coche.
func ignore_body(body: PhysicsBody3D) -> void:
	_ignored = body
	_refresh_exclude()


func _refresh_exclude() -> void:
	var rids: Array[RID] = []
	if _target is PhysicsBody3D:
		rids.append(_target.get_rid())
	if is_instance_valid(_ignored):
		rids.append(_ignored.get_rid())
	_view_query.exclude = rids


## Voltea hacia un punto durante unos segundos. Mover el ratón o la cámara la suelta
func watch(point: Vector3, seconds: float) -> void:
	_watch = point
	_watch_time = seconds
	_centering = false


func snap_to_target(foot_pitch := -0.15) -> void:
	_move_axis = Vector2.ZERO
	_rear_view = false
	_look_delay = 0.0
	lock_target = null
	_zoom = 0.0
	_impact = 0.0
	_centering = false
	if _driving:
		_yaw = _target.global_rotation.y
		_pitch = -0.24
		_desired_shoulder = 0.0
	else:
		_yaw = (_target as PlayerController).visual.global_rotation.y
		_pitch = foot_pitch
		_desired_shoulder = 0.0
	_desired_distance = _vehicle_distances()[_camera_mode] + _heli_extra() if _driving else FOOT_DISTANCES[_camera_mode]
	global_position = _target.global_position + Vector3.UP * _focus_height
	_view_distance = _desired_distance
	rotation = Vector3(_pitch, _yaw, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed("camera_mode"):
		_camera_mode = (_camera_mode + 1) % FOOT_DISTANCES.size()
		get_viewport().set_input_as_handled()
	if _driving and Input.is_action_pressed("look_back"):
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw -= event.relative.x * 0.003
		_pitch = clampf(_pitch - event.relative.y * 0.003, -0.95, -0.08 if _driving else 0.6)
		_look_delay = 2.5 if _driving else MOUSE_HOLD_FOOT
		_centering = false
		# Un roce del ratón no la suelta; moverlo de verdad, sí
		_watch_time -= event.relative.length() * 0.03


func _process(delta: float) -> void:
	if not is_instance_valid(_target):
		return
	var target_transform := _target.get_global_transform_interpolated()
	var look_back := _driving and Input.is_action_pressed("look_back")
	if _rear_view != look_back:
		_rear_view = look_back
		_view_distance = _desired_distance
	var heading := target_transform.basis.get_euler().y
	var stick := Controles.stick()
	var looking := Input.is_action_pressed("camera_look")
	if Input.is_action_just_pressed("camera_look"):
		_look_used = false
	if looking and not stick.is_zero_approx():
		_look_used = true
		_watch_time = 0.0
		_yaw -= stick.x * 2.6 * delta
		_pitch = clampf(_pitch - stick.y * 1.6 * delta, -0.85, -0.08 if _driving else 0.6)
		_look_delay = 2.0
		_centering = false
	if not _driving:
		heading = (_target as PlayerController).visual.get_global_transform_interpolated().basis.get_euler().y
	if Input.is_action_just_released("camera_look") and not _look_used and not aiming:
		_centering = true
		_center_heading = heading
		_look_delay = 0.0
	if not _rear_view:
		_look_delay = maxf(0.0, _look_delay - delta)
	var locked := is_instance_valid(lock_target) and not aiming and not _driving and not looking
	if locked:
		_centering = false
		var to_target := lock_target.get_global_transform_interpolated().origin - target_transform.origin
		if Vector2(to_target.x, to_target.z).length_squared() > 0.1:
			_yaw = lerp_angle(_yaw, atan2(-to_target.x, -to_target.z), 1.0 - exp(-7.0 * delta))
			var lock_pitch := clampf(atan2(to_target.y, Vector2(to_target.x, to_target.z).length()) - 0.15, -0.65, 0.55)
			_pitch = lerpf(_pitch, lock_pitch, 1.0 - exp(-5.0 * delta))
	elif _watch_time > 0.0 and not looking and not aiming and not _driving:
		_watch_time -= delta
		_look_delay = 0.6
		var to_watch := _watch - global_position
		_yaw = lerp_angle(_yaw, atan2(-to_watch.x, -to_watch.z), 1.0 - exp(-3.2 * delta))
		_pitch = lerpf(_pitch, clampf(atan2(to_watch.y, Vector2(to_watch.x, to_watch.z).length()), -0.5, 0.6), 1.0 - exp(-3.2 * delta))
	elif not looking and not aiming:
		if _centering or (_driving and _look_delay <= 0.0 and float(_target.get("signed_speed")) > 0.5):
			var goal := heading if _driving else _center_heading
			_yaw = lerp_angle(_yaw, goal, 1.0 - exp(-6.0 * delta))
			_pitch = lerpf(_pitch, -0.24 if _driving else -0.15, 1.0 - exp(-4.0 * delta))
			if absf(angle_difference(_yaw, goal)) < 0.02 and absf(_pitch - (-0.24 if _driving else -0.15)) < 0.02:
				_centering = false
		elif not _driving and _look_delay <= 0.0:
			_follow_travel(delta)
	var focus := target_transform.origin + Vector3.UP * _focus_height
	var nado: Node3D = (_target as PlayerController).nado if _target is PlayerController else null
	var nada: bool = nado != null and nado.activo
	if nada and not nado.buceando:
		# Flotando, la cámara mira desde arriba del agua
		focus.y = maxf(focus.y, nado.nivel + 0.8)
		_pitch = minf(_pitch, lerpf(_pitch, -0.12, 1.0 - exp(-6.0 * delta))) if _pitch > -0.12 else _pitch
	focus.y = lerpf(global_position.y, focus.y, 1.0 - exp(-12.0 * delta))
	global_position = focus
	# El vistazo trasero sigue al vehículo sin modificar la orientación manual
	rotation = Vector3(-0.32, heading + PI, 0.0) if _rear_view else Vector3(_pitch, _yaw, 0.0)
	if _impact > 0.0:
		_impact_time += delta
		rotation.x += 0.045 * _impact * sin(_impact_time * 37.0)
		rotation.z = 0.025 * _impact * sin(_impact_time * 24.0)
		_impact = move_toward(_impact, 0.0, delta * 3.4)
	_desired_shoulder = lerpf(_desired_shoulder, 0.65 if aiming and not _driving else 1.5 if _watch_time > 0.0 and not _driving else 0.0, 1.0 - exp(-12.0 * delta))
	var distance: float = _vehicle_distances()[_camera_mode] + _heli_extra() if _driving else 2.1 if aiming else FOOT_DISTANCES[_camera_mode]
	if _driving:
		distance += minf(float(_target.get("ground_speed")) * 0.035, 1.2)
	_desired_distance = lerpf(_desired_distance, distance, 1.0 - exp(-4.0 * delta))
	var target_fov := 58.0 if aiming and not _driving else 68.0
	if zoom_enabled and not _driving:
		_zoom = clampf(_zoom + Input.get_axis("sprint", "jump") * delta * 32.0, -8.0, 22.0)
		target_fov -= _zoom
	else:
		_zoom = 0.0
	if _target is DriveableCar:
		target_fov += minf(_target.ground_speed * 0.35, 11.0)
	elif _target is FlyableHelicopter:
		target_fov += minf(_target.ground_speed * 0.2, 8.0)
	camera.fov = lerpf(camera.fov, target_fov, 1.0 - exp(-3.0 * delta))
	_update_clearance(delta)
	camera.position.y = 0.0
	camera.rotation.x = 0.0
	_bajo = move_toward(_bajo, 1.0 if nada and nado.buceando else 0.0, delta * 3.5)
	if nada and _bajo > 0.0:
		_sumergir(nado.nivel - 0.5)


## Con el buzo la cámara también baja: se acerca un poco y, si no alcanza, se hunde hasta quedar bajo el agua
func _sumergir(techo: float) -> void:
	var sobra := camera.global_position.y - techo
	if sobra <= 0.0:
		return
	var sube := camera.global_position.y - global_position.y
	if sube > 0.0 and camera.position.z > 2.6:
		var cerca := maxf(clampf((techo - global_position.y) / sube, 0.0, 1.0), 2.6 / camera.position.z)
		camera.position.z *= lerpf(1.0, cerca, _bajo)
	var at := camera.global_position
	var meta := maxf(minf(at.y, techo), CityGrid.ground_y(at.x, at.z) + 0.3)
	camera.global_position.y = lerpf(at.y, minf(at.y, meta), smoothstep(0.0, 1.0, _bajo))
	# Bajó más que el buzo: levanta la vista para no perderlo por arriba de la pantalla
	camera.rotation.x = clampf(atan2(-camera.position.y, maxf(0.5, camera.position.z)), 0.0, 1.2)


## El giro automático sigue el avance sin girar también el rumbo de la
## misma pulsación. El margen angular absorbe pequeñas oscilaciones del stick.
func movement_direction(axis: Vector2) -> Vector3:
	if axis.is_zero_approx():
		_move_axis = Vector2.ZERO
		return Vector3.ZERO
	_watch_time = 0.0
	var manual := aiming or is_instance_valid(lock_target) or _centering or _look_delay > 0.0
	var unit := axis.normalized()
	if manual or _move_axis.dot(unit) < 0.99:
		_move_axis = unit
		_move_yaw = _yaw
	return Vector3(axis.x, 0.0, axis.y).rotated(Vector3.UP, _move_yaw)


## A pie la cámara se acomoda detrás de hacia donde avanza el personaje, más
## rápido al correr. Si caminas hacia la cámara no gira, para no dar vueltas.
func _follow_travel(delta: float) -> void:
	var body := _target as CharacterBody3D
	if body == null or _move_axis.is_zero_approx():
		return
	var flat := Vector2(body.velocity.x, body.velocity.z)
	var speed := flat.length()
	if speed < 0.8:
		return
	var travel := atan2(-flat.x, -flat.y)
	var off := absf(angle_difference(_yaw, travel))
	if off > FOLLOW_MAX_ANGLE:
		return
	# De frente sigue firme; de lado gira más suave y se va cerrando en curva
	var rate := clampf(speed / 4.3, 0.5, 2.2) * (2.4 if off < 0.7 else 1.4)
	_yaw = lerp_angle(_yaw, travel, 1.0 - exp(-rate * delta))
	_pitch = lerpf(_pitch, -0.15, 1.0 - exp(-1.5 * delta))


func _heli_extra() -> float:
	return (_target as FlyableHelicopter).camera_extra if _target is FlyableHelicopter else 0.0


func _vehicle_distances() -> Array:
	return HELI_DISTANCES if _target is FlyableHelicopter else CAR_DISTANCES


func _update_clearance(delta: float) -> void:
	var space := get_world_3d().direct_space_state
	_view_query.transform = Transform3D(Basis.IDENTITY, global_position)
	_view_query.motion = Vector3.ZERO
	var clear_origin := space.intersect_shape(_view_query, 1).is_empty()
	var fraction := 0.0
	if clear_origin:
		_view_query.motion = global_basis.x * _desired_shoulder + global_basis.z * _desired_distance
		fraction = space.cast_motion(_view_query)[0]
	var limit := _desired_distance * fraction
	_view_distance = minf(limit, lerpf(_view_distance, limit, 1.0 - exp(-9.0 * delta)))
	# Mantener el hombro en el mismo segmento que se comprobó al barrer
	arm.position.x = _desired_shoulder * (_view_distance / _desired_distance)
	camera.position.z = _view_distance
