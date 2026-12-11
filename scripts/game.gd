extends Node3D

const PLAYER_SPAWN := Vector3(0.0, 0.05, 12.0)
const CAR_SPAWN := Transform3D(Basis.IDENTITY, Vector3(3.0, 0.05, 8.0))

var _current_vehicle: DriveableCar
var _exit_query := PhysicsShapeQueryParameters3D.new()
var _notice_time: float = 0.0

@onready var player: PlayerController = $Player
@onready var car: DriveableCar = $Car
@onready var camera_rig: FollowCameraRig = $CameraRig
@onready var hud: GameHud = $HUD


func _ready() -> void:
	_register_inputs()
	player.view_camera = camera_rig.camera
	_exit_query.shape = player.body_shape.shape
	_exit_query.collision_mask = 3
	_exit_query.exclude = [player.get_rid()]
	hud.pause_requested.connect(_toggle_pause)
	hud.reset_requested.connect(_restart)
	camera_rig.follow(player, false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _register_inputs() -> void:
	var bindings := {
		"move_forward": [KEY_W, KEY_UP], "move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"sprint": [KEY_SHIFT], "jump_brake": [KEY_SPACE],
		"interact": [KEY_E], "recover": [KEY_R], "pause": [KEY_ESCAPE, KEY_P],
	}
	for action: String in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key: int in bindings[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			if not InputMap.action_has_event(action, event):
				InputMap.action_add_event(action, event)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_toggle_pause()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and not get_tree().paused:
		_toggle_pause()


func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	_notice_time = maxf(0.0, _notice_time - delta)
	if Input.is_action_just_pressed("recover"):
		_recover()
	if Input.is_action_just_pressed("interact"):
		if _current_vehicle != null:
			_try_exit()
		elif player.global_position.distance_to(car.global_position) < 3.8 and absf(car.signed_speed) < 1.5:
			_enter_car()
	_update_hud()
	if player.global_position.y < -10.0 or car.global_position.y < -10.0:
		_recover()


func _enter_car() -> void:
	_current_vehicle = car
	player.sit_in_vehicle()
	car.driver_active = true
	camera_rig.follow(car, true)
	_notice("COBRE GT  /  Listo para salir")


func _try_exit() -> void:
	if absf(car.signed_speed) > 1.5:
		_notice("Frena antes de bajar del coche")
		return
	for local_exit in [Vector3(-2.4, 0.0, 0.0), Vector3(2.4, 0.0, 0.0), Vector3(0.0, 0.0, 3.3)]:
		var candidate: Vector3 = car.to_global(local_exit)
		var floor_ray := PhysicsRayQueryParameters3D.create(candidate + Vector3.UP * 2.5, candidate + Vector3.DOWN * 3.0, 1)
		var floor_hit := get_world_3d().direct_space_state.intersect_ray(floor_ray)
		if floor_hit.is_empty():
			continue
		var floor_position: Vector3 = floor_hit["position"]
		candidate.y = floor_position.y + 0.08
		_exit_query.transform = Transform3D(Basis.IDENTITY, candidate + player.body_shape.position)
		if not get_world_3d().direct_space_state.intersect_shape(_exit_query, 1).is_empty():
			continue
		car.park()
		player.stand_at(candidate)
		player.visual.rotation.y = car.rotation.y
		_current_vehicle = null
		camera_rig.follow(player, false)
		_notice("De vuelta a pie")
		return
	_notice("Acerca el coche a una zona con espacio para bajar")


func _update_hud() -> void:
	var driving := _current_vehicle != null
	var near_car := player.global_position.distance_to(car.global_position) < 3.8
	var prompt := ""
	if driving and absf(car.signed_speed) <= 1.5:
		prompt = "E   BAJAR DEL COCHE"
	elif not driving and near_car and absf(car.signed_speed) < 1.5:
		prompt = "E   SUBIR AL COBRE GT"
	var speed := absf(car.signed_speed) * 3.6 if driving else Vector2(player.velocity.x, player.velocity.z).length() * 3.6
	hud.update_status(driving, speed, prompt)
	if _notice_time <= 0.0:
		hud.show_notice("")


func _notice(text: String) -> void:
	hud.show_notice(text)
	_notice_time = 3.0


func _recover() -> void:
	car.reset_at(CAR_SPAWN)
	if _current_vehicle == null:
		player.stand_at(PLAYER_SPAWN)
	camera_rig.snap_to_target()
	_notice("De vuelta al inicio")


func _toggle_pause() -> void:
	var paused := not get_tree().paused
	get_tree().paused = paused
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED
	hud.show_pause(paused)


func _restart() -> void:
	car.park()
	car.reset_at(CAR_SPAWN)
	_current_vehicle = null
	player.stand_at(PLAYER_SPAWN)
	camera_rig.follow(player, false)
	if get_tree().paused:
		_toggle_pause()
	_notice("Explora Puerto Cobre")
