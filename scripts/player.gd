class_name PlayerController
extends CharacterBody3D

signal died

@export var walk_speed: float = 4.3
@export var run_speed: float = 7.0
@export var acceleration: float = 38.0
@export var jump_speed: float = 6.0

const JUMP_BUFFER := 0.12
const EDGE_GRACE := 0.09
const Controles := preload("res://scripts/controles.gd")
var _jump_pending := 0.0
var _ground_grace := 0.0
var stamina := 1.0
var exhausted := false
var _tap_window := 0.0
var _sprint_grace := 0.0
var _stamina_delay := 0.0
var _running_jump := false
var _landing := 0.0
var _landing_strength := 0.0
var _sprint_seconds := 12.0
var _recovery_seconds := 6.0

var weapons: WeaponInventory
var _punch_pose := preload("res://scripts/punch_pose.gd").new()
var view_camera: Camera3D
var health: float = 100.0
var armor: float = 0.0
var max_health: float = 100.0
var max_armor: float = 100.0
var is_dead: bool = false
var controls_locked: bool = false
var hurt_flash: float = 0.0
var _knock: Vector3 = Vector3.ZERO
var _knock_up: float = 0.0
var _clips: Dictionary = {}
var _active_animation: StringName
var _hit_audio: AudioStreamPlayer
var _next_hit_sound_msec: int = 0
var _foot_audio: AudioStreamPlayer
var _step_progress := 0.0
var _walking_stride := 2.5
var _running_stride := 3.5
var _foot_armed := false
var _foot_tracking := false
var _foot_last_position := Vector3.ZERO

@onready var visual: Node3D = $Visual
@onready var body_shape: CollisionShape3D = $CollisionShape3D
@onready var animator: AnimationPlayer = $Visual/Model.find_child("AnimationPlayer", true, false)


var _contact := preload("res://scripts/contact_shadow.gd").new(Vector2(0.91, 0.66))


func _ready() -> void:
	visual.add_child(_contact)
	animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	for clip in animator.get_animation_list():
		for suffix in ["Idle", "Walk", "Run", "Jump", "RunningJump", "Death", "Punch", "Sitting", "Standing"]:
			if String(clip).ends_with("Man_" + suffix):
				_clips[suffix] = clip
				if suffix in ["Idle", "Walk", "Run"]:
					animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
				elif suffix in ["Death", "Punch", "Sitting", "Standing"]:
					animator.get_animation(clip).loop_mode = Animation.LOOP_NONE
	# Cada ciclo de la animación contiene dos apoyos
	if _clips.has("Walk"):
		_walking_stride = maxf(0.1, animator.get_animation(_clips["Walk"]).length * walk_speed * 0.5)
	if _clips.has("Run"):
		_running_stride = maxf(0.1, animator.get_animation(_clips["Run"]).length * run_speed * 0.5)
	reset_vitals()
	_play_animation("Idle")
	weapons = WeaponInventory.new()
	weapons.name = "Armas"
	add_child(weapons)
	if _clips.has("Punch") and weapons.arm_pose != null:
		weapons.arm_pose.get_skeleton().add_child(_punch_pose)
		_punch_pose.configure(animator.get_animation(_clips["Punch"]))
	else:
		_punch_pose.free()


func _physics_process(delta: float) -> void:
	if is_instance_valid(_punch_pose):
		_punch_pose.progress = weapons.punch_progress
		_punch_pose.mirror = weapons.combo_step == 2
	hurt_flash = maxf(0.0, hurt_flash - delta)
	var can_move := not controls_locked and not is_dead
	if _foot_tracking and global_position.distance_squared_to(_foot_last_position) > 0.25:
		_reset_footsteps()
	var was_grounded := is_on_floor()
	var input_axis := Controles.stick() if can_move and not Input.is_action_pressed("camera_look") else Vector2.ZERO
	var forward := -view_camera.global_basis.z
	var right := view_camera.global_basis.x
	forward.y = 0.0
	right.y = 0.0
	var direction := (right.normalized() * input_axis.x - forward.normalized() * input_axis.y)
	var sprinting := _sprint(delta, can_move and input_axis.length_squared() > 0.04)
	var speed := run_speed if sprinting else walk_speed
	if weapons.zoom_enabled():
		speed = walk_speed * 0.55
	_jump_pending = maxf(0.0, _jump_pending - delta)
	_ground_grace = EDGE_GRACE if is_on_floor() else maxf(0.0, _ground_grace - delta)
	if can_move and not weapons.zoom_enabled() and Input.is_action_just_pressed("jump"):
		_jump_pending = JUMP_BUFFER
	if _knock.length_squared() > 0.25:
		velocity.x = _knock.x
		velocity.z = _knock.z
		_knock = _knock.move_toward(Vector3.ZERO, 26.0 * delta)
	else:
		_knock = Vector3.ZERO
		var horizontal := Vector3(velocity.x, 0.0, velocity.z)
		var rate := acceleration
		if not is_on_floor():
			rate = 10.0 if not direction.is_zero_approx() else 1.5
		elif direction.is_zero_approx() or horizontal.dot(direction) < 0.0:
			rate = 55.0
		horizontal = horizontal.move_toward(direction * speed, rate * delta)
		velocity.x = horizontal.x
		velocity.z = horizontal.z
	if _knock_up > 0.0:
		velocity.y = maxf(velocity.y, _knock_up)
		_knock_up = 0.0
		_clear_jump()
	elif can_move and _jump_pending > 0.0 and _ground_grace > 0.0:
		_running_jump = sprinting and Vector2(velocity.x, velocity.z).length() > walk_speed
		velocity.y = jump_speed * (1.08 if _running_jump else 1.0)
		_landing = 0.0
		_clear_jump()
	elif is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y = maxf(velocity.y - 18.0 * delta, -45.0)
	var fall_speed := maxf(-velocity.y, 0.0)
	move_and_slide()
	if is_on_floor() and not was_grounded and fall_speed > 3.0:
		_landing = 0.18
		_landing_strength = clampf((fall_speed - 3.0) * 0.026, 0.04, 0.19)
		_running_jump = false
	_landing = maxf(_landing - delta, 0.0)
	visual.position.y = -_landing_strength * sin(PI * _landing / 0.18)
	_contact.visible = is_on_floor()
	_update_footsteps(can_move, was_grounded, fall_speed)
	if not _knock.is_zero_approx():
		for index in get_slide_collision_count():
			var normal := get_slide_collision(index).get_normal()
			if absf(normal.y) < 0.5 and _knock.dot(normal) < 0.0:
				_knock = _knock.slide(normal)
	var actual := get_real_velocity()
	actual.y = 0.0
	if direction.length_squared() > 0.01 and not weapons.holding_pose():
		var facing := actual.normalized() if actual.length_squared() > 0.04 else direction
		var heading := atan2(-facing.x, -facing.z)
		visual.rotation.y = lerp_angle(visual.rotation.y, heading, 1.0 - exp(-14.0 * delta))
	_update_animation(actual.length())


func _sprint(delta: float, moving: bool) -> bool:
	_tap_window = maxf(0.0, _tap_window - delta)
	_sprint_grace = maxf(0.0, _sprint_grace - delta)
	var eligible := moving and not weapons.zoom_enabled() and not Input.is_action_pressed("walk_slow")
	if eligible and Input.is_action_just_pressed("sprint"):
		if _tap_window > 0.0:
			_sprint_grace = 0.38
		_tap_window = 0.38
	var running := eligible and not exhausted and (Input.is_action_pressed("sprint") or _sprint_grace > 0.0)
	if running and is_on_floor() and _sprint_seconds > 0.0 and get_position_delta().length_squared() > 0.00001:
		_stamina_delay = 0.55
		if _sprint_grace <= 0.0:
			stamina = maxf(0.0, stamina - delta / _sprint_seconds)
			exhausted = stamina <= 0.0
	else:
		recover_stamina(delta)
	return running


func recover_stamina(delta: float) -> void:
	_stamina_delay = maxf(0.0, _stamina_delay - delta)
	if _stamina_delay <= 0.0:
		stamina = minf(1.0, stamina + delta / _recovery_seconds)
		if stamina >= 0.3:
			exhausted = false


func _reset_motion() -> void:
	_tap_window = 0.0
	_sprint_grace = 0.0
	_running_jump = false
	_landing = 0.0
	visual.position.y = 0.0
	_reset_footsteps()
	_clear_jump()


func _clear_jump() -> void:
	_jump_pending = 0.0
	_ground_grace = 0.0


func _reset_footsteps() -> void:
	_step_progress = 0.0
	_foot_armed = false
	_foot_tracking = false


func _update_footsteps(can_move: bool, was_grounded: bool, fall_speed: float) -> void:
	_foot_last_position = global_position
	_foot_tracking = true
	if not can_move:
		_foot_armed = false
		_step_progress = 0.0
		return
	if not is_on_floor():
		return
	if not was_grounded:
		_step_progress = 0.0
		if _foot_armed and fall_speed > 3.0:
			_foot_audio = Sonidos.play_step(self, _foot_audio, CityGrid.ground_at(global_position), clampf((fall_speed - 3.0) / 12.0, 0.15, 1.0), true)
	_foot_armed = true
	if was_grounded and _knock.is_zero_approx():
		var travelled := get_position_delta()
		travelled.y = 0.0
		var running: bool = _active_animation == _clips.get("Run")
		_step_progress += travelled.length() / (_running_stride if running else _walking_stride)
		if _step_progress >= 1.0:
			_step_progress = fmod(_step_progress, 1.0)
			_foot_audio = Sonidos.play_step(self, _foot_audio, CityGrid.ground_at(global_position), 0.85 if running else 0.62)


func _update_animation(speed: float) -> void:
	if is_dead and _clips.has("Death"):
		animator.speed_scale = 1.0
		_play_animation("Death")
		return
	if not is_on_floor():
		var jump := "RunningJump" if _running_jump else "Jump"
		_play_animation(jump)
		if _clips.has(jump):
			var flight := 2.0 * jump_speed * (1.08 if _running_jump else 1.0) / 18.0
			animator.speed_scale = animator.get_animation(_clips[jump]).length / maxf(0.25, flight)
	elif speed > (5.2 if _active_animation == _clips.get("Run") else 5.8):
		_play_animation("Run")
		animator.speed_scale = clampf(speed / maxf(run_speed, 0.01), 0.1, 1.5)
	elif speed > 0.2:
		_play_animation("Walk")
		animator.speed_scale = clampf(speed / maxf(walk_speed, 0.01), 0.1, 1.5)
	else:
		animator.speed_scale = 1.0
		_play_animation("Idle")


func _play_animation(suffix: String) -> void:
	if not _clips.has(suffix):
		return
	var clip: StringName = _clips[suffix]
	if clip != _active_animation:
		animator.play(clip, 0.12)
		_active_animation = clip


func reset_vitals() -> void:
	_reset_motion()
	stamina = 1.0
	exhausted = false
	_stamina_delay = 0.0
	_sprint_seconds = Ajustes.num("jugador", "segundos_carrera")
	_recovery_seconds = maxf(0.1, Ajustes.num("jugador", "segundos_recuperacion"))
	max_health = Ajustes.num("jugador", "vida_maxima")
	max_armor = Ajustes.num("jugador", "blindaje_maximo")
	health = max_health
	armor = minf(max_armor, Ajustes.num("jugador", "blindaje_inicial"))
	is_dead = false
	controls_locked = false
	hurt_flash = 0.0
	_knock = Vector3.ZERO
	_knock_up = 0.0


## Daño sin escalar. Aquí se aplica el multiplicador del jugador y el blindaje
func apply_damage(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	amount *= Ajustes.num("jugador", "multiplicador_danio")
	var now := Time.get_ticks_msec()
	if amount > 0.0 and now >= _next_hit_sound_msec:
		_hit_audio = Sonidos.play_hit(self, _hit_audio)
		_next_hit_sound_msec = now + 167
	var absorbed := minf(armor, amount)
	armor -= absorbed
	health -= amount - absorbed
	hurt_flash = 0.35
	if health <= 0.0:
		health = 0.0
		is_dead = true
		died.emit()


func jump_from_car(motion: Vector3) -> void:
	var planar := Vector3(motion.x, 0.0, motion.z)
	_knock = (planar * 0.55).limit_length(10.0)
	_knock_up = 2.6
	_running_jump = true
	apply_damage(maxf(0.0, planar.length() - 8.0) * 2.0)


func hit_by_vehicle(car_velocity: Vector3, speed: float) -> void:
	apply_damage(maxf(0.0, speed - 4.0) * Ajustes.num("jugador", "danio_por_atropello"))
	_knock = Vector3(car_velocity.x, 0.0, car_velocity.z) * 0.6
	_knock_up = minf(6.0, speed * 0.3)


func collect(kind: String) -> bool:
	if is_dead:
		return false
	if kind == "vida":
		if health >= max_health:
			return false
		health = minf(max_health, health + Ajustes.num("jugador", "vida_botiquin"))
		return true
	if kind != "blindaje":
		return weapons.collect(kind)
	if armor >= max_armor:
		return false
	armor = minf(max_armor, armor + Ajustes.num("jugador", "blindaje_chaleco"))
	return true


func sit_in_vehicle() -> void:
	if is_instance_valid(_punch_pose):
		_punch_pose.progress = -1.0
	_reset_motion()
	velocity = Vector3.ZERO
	visible = false
	set_physics_process(false)
	collision_layer = 0
	collision_mask = 0


## Para animaciones guiadas desde fuera (subir y bajar del coche): sin física ni colisiones
func begin_scripted() -> void:
	if is_instance_valid(_punch_pose):
		_punch_pose.progress = -1.0
	_reset_motion()
	velocity = Vector3.ZERO
	_knock = Vector3.ZERO
	_knock_up = 0.0
	visible = true
	set_physics_process(false)
	collision_layer = 0
	collision_mask = 0


func end_scripted(spot: Vector3) -> void:
	var yaw := visual.rotation.y
	stand_at(spot)
	visual.rotation.y = yaw


func play_clip(suffix: String, speed: float = 1.0) -> void:
	if not _clips.has(suffix):
		return
	animator.speed_scale = speed
	animator.play(_clips[suffix], 0.15)
	_active_animation = _clips[suffix]


func clip_length(suffix: String) -> float:
	return animator.get_animation(_clips[suffix]).length if _clips.has(suffix) else 1.0


func stand_at(exit_position: Vector3) -> void:
	_reset_motion()
	global_position = exit_position
	velocity = Vector3.ZERO
	_knock = Vector3.ZERO
	_knock_up = 0.0
	visible = true
	collision_layer = 4
	collision_mask = 7
	set_physics_process(true)
	reset_physics_interpolation()
	_active_animation = &""
