class_name PlayerController
extends CharacterBody3D

signal died

@export var walk_speed: float = 5.8
@export var run_speed: float = 7.0
@export var acceleration: float = 38.0
@export var jump_speed: float = 6.0

const JUMP_BUFFER := 0.12
const EDGE_GRACE := 0.09
const Controles := preload("res://scripts/controles.gd")
## Nada en el mar, el lago y el río (nado.gd)
var nado := preload("res://scripts/nado.gd").new()
var _jump_pending := 0.0
var _ground_grace := 0.0
var stamina := 1.0
var exhausted := false
var _tap_window := 0.0
var _sprint_grace := 0.0
var _stamina_delay := 0.0
var _running_jump := false
var _jump_ascent := false
var _landing := 0.0
var _landing_strength := 0.0
var _sprint_seconds := 12.0
var _recovery_seconds := 6.0

var weapons: WeaponInventory
var _punch_pose := preload("res://scripts/punch_pose.gd").new()
var _cross_pose := preload("res://scripts/punch_pose.gd").new()
var _hit_poses: Array = []
var _hit_pose: Node
var _hit_time := -1.0
## Agachado (tecla V o el stick izquierdo hundido)
var crouching := false
var _land_time := 0.0
## Saltó de un coche en marcha: rueda por el suelo al caer
var _bailing := false
var _roll_time := 0.0
var camera_rig: FollowCameraRig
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
var _sprint_stride := 3.2
var _foot_armed := false
var _foot_tracking := false
var _foot_last_position := Vector3.ZERO
## Coche en el que va sentado y visible, con las manos al volante
var riding: Node3D
var driving_pose: DrivingPose
var _ride_offset := Vector3.ZERO
## Cuadro del clip Sitting en el que ya está sentado (con los clips UAL, el de manejar)
var seated_time := 0.8
## Clips de la Universal Animation Library (Quaternius, CC0) ya pasados al cuerpo del jugador
const UAL_LIBRARY := "res://assets/animations/ual_hombre.res"
const Cuerpo := preload("res://scripts/cuerpo.gd")
const NADO_LIBRARY := "res://assets/animations/nado_luis.res"
const UAL_CLIPS := {
	"Idle": "Idle", "Walk": "Walk", "Run": "Jog_Fwd", "Sprint": "Sprint", "Jump": "Jump", "RunningJump": "Jump", "Land": "Jump_Land",
	"Death": "Death01", "Punch": "Punch_Jab", "Cross": "Punch_Cross", "Sitting": "Driving", "SitDown": "Sitting_Enter",
	"Standing": "Sitting_Exit", "Crouch": "Crouch_Idle", "CrouchWalk": "Crouch_Fwd", "PistolIdle": "Pistol_Idle",
	"HitChest": "Hit_Chest", "HitHead": "Hit_Head", "Roll": "Roll",
}
## Velocidad a la que cada clip pisa sin patinar, medida con la suela de apoyo en tools/bake_cuerpos.gd.
## Caminar es lento (Shift o el stick a medias); moverse normal ya es trotar, como en GTA
const UAL_SPEED := {"Walk": 1.05, "Run": 5.6, "Sprint": 8.4, "CrouchWalk": 0.6}
## Desde esta velocidad el trote pasa a carrera abierta. Para volver al trote baja un poco más
const SPRINT_FROM := 8.2
const SPRINT_UNTIL := 7.4
## Inclinación del cuerpo: hacia adelante al correr y hacia adentro en las vueltas, en radianes
const LEAN_FORWARD := 0.13
const LEAN_TURN := 0.2
var _lean := Vector2.ZERO
## Mezcla entre animaciones de movimiento, en segundos
const LOCOMOTION_BLEND := 0.22
var _clip_speed := {}
## Respaldo inclinado hacia atrás, como en un asiento de coche
const RECLINE := 0.2
## Cadera respecto a los pies cuando está sentado, en el espacio de Visual
var _seated_hip := Vector3(0.0, 0.5, 0.0)
var _seated_head := Vector3(0.0, 1.25, 0.0)
## Del hueso de la cabeza a la coronilla
const HEAD_TOP := 0.22

@onready var visual: Node3D = $Visual
@onready var body_shape: CollisionShape3D = $CollisionShape3D
@onready var animator: AnimationPlayer = $Visual/Model.find_child("AnimationPlayer", true, false)


var _contact := preload("res://scripts/contact_shadow.gd").new(Vector2(0.91, 0.66))


func _ready() -> void:
	visual.add_child(_contact)
	nado.preparar(self)
	# Se avanza en cada cuadro dibujado: a 60 Hz los brazos y piernas iban a saltos
	# en pantallas más rápidas, aunque el cuerpo se moviera interpolado
	animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	for clip in animator.get_animation_list():
		for suffix in ["Idle", "Walk", "Run", "Jump", "RunningJump", "Death", "Punch", "Sitting", "Standing"]:
			if String(clip).ends_with("Man_" + suffix):
				_clips[suffix] = clip
				if suffix in ["Idle", "Walk", "Run"]:
					animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
				elif suffix in ["Death", "Punch", "Sitting", "Standing"]:
					animator.get_animation(clip).loop_mode = Animation.LOOP_NONE
	_clip_speed = {"Walk": walk_speed, "Run": run_speed}
	if ResourceLoader.exists(UAL_LIBRARY):
		animator.add_animation_library("ual", load(UAL_LIBRARY))
		for key: String in UAL_CLIPS:
			_clips[key] = StringName("ual/" + UAL_CLIPS[key])
		_clip_speed = UAL_SPEED.duplicate()
		if ResourceLoader.exists(NADO_LIBRARY):
			animator.add_animation_library("nado", Cuerpo.ajustar(load(NADO_LIBRARY), visual.find_children("*", "Skeleton3D", true, false)[0]))
			_clips["Swim"] = &"nado/Swim_Fwd"
			_clips["SwimIdle"] = &"nado/Swim_Idle"
			_clips["Crawl"] = &"nado/Crawl"
			_clips["Arrow"] = &"nado/Arrow"
			_clips["Climb"] = &"nado/Climb"
		seated_time = 0.0
	# Cada ciclo de la animación contiene dos apoyos
	if _clips.has("Walk"):
		_walking_stride = maxf(0.1, animator.get_animation(_clips["Walk"]).length * _clip_speed["Walk"] * 0.5)
	if _clips.has("Run"):
		_running_stride = maxf(0.1, animator.get_animation(_clips["Run"]).length * _clip_speed["Run"] * 0.5)
	if _clips.has("Sprint"):
		_sprint_stride = maxf(0.1, animator.get_animation(_clips["Sprint"]).length * _clip_speed["Sprint"] * 0.5)
	reset_vitals()
	_play_animation("Idle")
	weapons = WeaponInventory.new()
	weapons.name = "Armas"
	add_child(weapons)
	_measure_seated_hip()
	driving_pose = DrivingPose.attach(visual)
	if driving_pose != null and weapons.arm_pose != null:
		# Antes que la pose de apuntar, así el brazo derecho apunta aunque vayas al volante
		driving_pose.get_parent().move_child(driving_pose, weapons.arm_pose.get_index())
	if _clips.has("Punch") and weapons.arm_pose != null:
		weapons.arm_pose.get_skeleton().add_child(_punch_pose)
		_punch_pose.configure(animator.get_animation(_clips["Punch"]))
	else:
		_punch_pose.free()
	if _clips.has("Cross") and weapons.arm_pose != null:
		weapons.arm_pose.get_skeleton().add_child(_cross_pose)
		_cross_pose.configure(animator.get_animation(_clips["Cross"]))
	else:
		_cross_pose.free()
	# Sacudida del torso al recibir un golpe o un balazo, sin cortar el paso
	for key in ["HitChest", "HitHead"]:
		if _clips.has(key) and weapons.arm_pose != null:
			var pose: Node = preload("res://scripts/punch_pose.gd").new()
			weapons.arm_pose.get_skeleton().add_child(pose)
			pose.configure(animator.get_animation(_clips[key]))
			_hit_poses.append(pose)


func _physics_process(delta: float) -> void:
	var cross := is_instance_valid(_cross_pose) and weapons.combo_step == 2
	if is_instance_valid(_punch_pose):
		_punch_pose.progress = -1.0 if cross else weapons.punch_progress
		_punch_pose.mirror = weapons.combo_step == 2 and not is_instance_valid(_cross_pose)
	if is_instance_valid(_cross_pose):
		_cross_pose.progress = weapons.punch_progress if cross else -1.0
	if _hit_pose != null:
		_hit_time += delta / Ajustes.num("jugador", "segundos_golpe_recibido")
		_hit_pose.progress = _hit_time if _hit_time < 1.0 else -1.0
		if _hit_time >= 1.0:
			_hit_pose = null
	hurt_flash = maxf(0.0, hurt_flash - delta)
	if nado.paso(delta):
		return
	var can_move := not controls_locked and not is_dead
	if _foot_tracking and global_position.distance_squared_to(_foot_last_position) > 0.25:
		_reset_footsteps()
	var was_grounded := is_on_floor()
	var input_axis := Controles.stick() if can_move and not Input.is_action_pressed("camera_look") else Vector2.ZERO
	if Input.is_action_pressed("walk_slow"):
		# Con Shift se camina de verdad (~1.5 m/s); sin él se trota
		input_axis = input_axis.limit_length(0.35)
	var direction := camera_rig.movement_direction(input_axis)
	if can_move and _clips.has("Crouch") and is_on_floor() and Input.is_action_just_pressed("crouch"):
		crouching = not crouching
	if crouching and (not can_move or Input.is_action_just_pressed("sprint")):
		crouching = false
	var sprinting := _sprint(delta, can_move and not crouching and input_axis.length_squared() > 0.04)
	var speed := Ajustes.num("jugador", "velocidad_correr") if sprinting else walk_speed
	if crouching:
		speed = walk_speed * Ajustes.num("jugador", "velocidad_agachado")
	if weapons.zoom_enabled():
		speed = walk_speed * 0.55
	speed *= nado.vadeo
	_jump_pending = maxf(0.0, _jump_pending - delta)
	_ground_grace = EDGE_GRACE if is_on_floor() else maxf(0.0, _ground_grace - delta)
	if can_move and not weapons.zoom_enabled() and Input.is_action_just_pressed("jump"):
		if crouching:
			crouching = false
		else:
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
		_jump_ascent = true
	elif is_on_floor():
		_jump_ascent = false
		velocity.y = -0.5
	else:
		_jump_ascent = _jump_ascent and velocity.y > 0.0
		var short_jump := _jump_ascent and not Input.is_action_pressed("jump")
		var gravity := 18.0 * (2.2 if short_jump else 1.0)
		velocity.y = maxf(velocity.y - gravity * delta, -45.0)
	var fall_speed := maxf(-velocity.y, 0.0)
	move_and_slide()
	if is_on_floor() and not was_grounded and _bailing and _clips.has("Roll"):
		_bailing = false
		_roll_time = animator.get_animation(_clips["Roll"]).length / 1.25
	if is_on_floor() and not was_grounded and fall_speed > 3.0:
		_landing = 0.18
		_landing_strength = clampf((fall_speed - 3.0) * 0.026, 0.04, 0.19)
		_running_jump = false
		if fall_speed > 7.0:
			_land_time = 0.35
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
		var before := visual.rotation.y
		visual.rotation.y = lerp_angle(visual.rotation.y, heading, 1.0 - exp(-(9.0 if sprinting else 14.0) * delta))
		_update_lean(delta, actual.length(), angle_difference(before, visual.rotation.y) / delta)
	else:
		_update_lean(delta, 0.0, 0.0)
	_update_animation(actual.length())
	if nado.clavado:
		nado.posar_clavado(delta)


## El cuerpo se echa hacia adelante según la velocidad y se ladea hacia adentro de la curva
func _update_lean(delta: float, speed: float, turning: float) -> void:
	var goal := Vector2.ZERO
	if is_on_floor() and _roll_time <= 0.0 and not crouching and not weapons.zoom_enabled():
		goal.x = -LEAN_FORWARD * smoothstep(5.0, 11.5, speed)
		goal.y = clampf(turning * speed * 0.0075, -LEAN_TURN, LEAN_TURN)
	_lean = _lean.lerp(goal, 1.0 - exp(-8.0 * delta))
	visual.rotation.x = _lean.x
	visual.rotation.z = _lean.y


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
	nado.reiniciar()
	_bailing = false
	_roll_time = 0.0
	_tap_window = 0.0
	_sprint_grace = 0.0
	_running_jump = false
	_landing = 0.0
	visual.position.y = 0.0
	_lean = Vector2.ZERO
	visual.rotation = Vector3(0.0, visual.rotation.y, 0.0)
	_reset_footsteps()
	_clear_jump()


func _clear_jump() -> void:
	_jump_pending = 0.0
	_ground_grace = 0.0
	_jump_ascent = false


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
		var sprint: bool = _clips.has("Sprint") and _active_animation == _clips["Sprint"]
		var running: bool = sprint or _active_animation == _clips.get("Run")
		_step_progress += travelled.length() / (_sprint_stride if sprint else _running_stride if running else _walking_stride)
		if _step_progress >= 1.0:
			_step_progress = fmod(_step_progress, 1.0)
			_foot_audio = Sonidos.play_step(self, _foot_audio, CityGrid.ground_at(global_position), 1.0 if sprint else 0.85 if running else 0.62)


func _update_animation(speed: float) -> void:
	_land_time = maxf(0.0, _land_time - get_physics_process_delta_time())
	_roll_time = maxf(0.0, _roll_time - get_physics_process_delta_time())
	if is_dead and _clips.has("Death"):
		animator.speed_scale = 1.0
		_play_animation("Death")
		return
	if _roll_time > 0.0:
		animator.speed_scale = 1.25
		_play_animation("Roll", 0.08)
		return
	if nado.clavado and not is_on_floor():
		_play_animation("Arrow", 0.25)
		animator.speed_scale = 0.4
	elif not is_on_floor():
		var jump := "RunningJump" if _running_jump else "Jump"
		_play_animation(jump)
		if _clips.has(jump) and not String(_clips[jump]).begins_with("ual/"):
			var flight := 2.0 * jump_speed * (1.08 if _running_jump else 1.0) / 18.0
			animator.speed_scale = animator.get_animation(_clips[jump]).length / maxf(0.25, flight)
		else:
			animator.speed_scale = 1.0
	elif crouching:
		if speed > 0.2:
			_play_animation("CrouchWalk")
			animator.speed_scale = clampf(speed / _clip_speed.get("CrouchWalk", 1.9), 0.3, 1.6)
		else:
			animator.speed_scale = 1.0
			_play_animation("Crouch")
	elif _land_time > 0.0 and speed < 1.0 and _clips.has("Land"):
		# Solo el final del clip, cuando ya toca el suelo
		if _active_animation != _clips["Land"]:
			_play_animation("Land")
			animator.seek(animator.current_animation_length * 0.55, true)
		animator.speed_scale = 1.4
	elif _clips.has("Sprint") and speed > (SPRINT_UNTIL if _active_animation == _clips["Sprint"] else SPRINT_FROM):
		_play_animation("Sprint", LOCOMOTION_BLEND)
		animator.speed_scale = clampf(speed / _clip_speed["Sprint"], 0.7, 1.5)
	elif speed > (1.9 if _active_animation in [_clips.get("Run"), _clips.get("Sprint")] else 2.4):
		_play_animation("Run", LOCOMOTION_BLEND)
		animator.speed_scale = clampf(speed / maxf(_clip_speed["Run"], 0.01), 0.5, 2.0)
	elif speed > 0.2:
		_play_animation("Walk", LOCOMOTION_BLEND)
		animator.speed_scale = clampf(speed / maxf(_clip_speed["Walk"], 0.01), 0.5, 1.7)
	else:
		animator.speed_scale = 1.0
		# El arma la sostiene WeaponArmPose; Pistol_Idle dejaba la mano izquierda flotando
		_play_animation("Idle", LOCOMOTION_BLEND)


func _play_animation(suffix: String, blend := 0.12) -> void:
	if not _clips.has(suffix):
		return
	var clip: StringName = _clips[suffix]
	if clip != _active_animation:
		# Entre trote y carrera se conserva la zancada: el pie que venía adelante sigue adelante
		var stride := -1.0
		if suffix in ["Run", "Sprint"] and _active_animation in [_clips.get("Run"), _clips.get("Sprint")] and animator.current_animation_length > 0.0:
			stride = animator.current_animation_position / animator.current_animation_length
		animator.play(clip, blend)
		if stride >= 0.0:
			animator.seek(stride * animator.current_animation_length)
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
	crouching = false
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
	if not _hit_poses.is_empty() and amount >= Ajustes.num("jugador", "danio_para_sacudida"):
		_hit_pose = _hit_poses[randi() % _hit_poses.size()]
		_hit_time = 0.0
	if health <= 0.0:
		health = 0.0
		is_dead = true
		died.emit()


func jump_from_car(motion: Vector3) -> void:
	var planar := Vector3(motion.x, 0.0, motion.z)
	_knock = (planar * 0.55).limit_length(10.0)
	_knock_up = 2.6
	_running_jump = true
	_bailing = true
	if planar.length_squared() > 1.0:
		visual.rotation.y = atan2(-planar.x, -planar.z)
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


func sit_in_vehicle(car: Node3D = null, seat_offset := Vector3.ZERO) -> void:
	if is_instance_valid(_punch_pose):
		_punch_pose.progress = -1.0
	_reset_motion()
	velocity = Vector3.ZERO
	visible = car != null
	set_physics_process(false)
	collision_layer = 0
	collision_mask = 0
	riding = car
	_ride_offset = seat_offset
	if car == null:
		return
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _clips.has("Sitting"):
		# Sin mezcla: con la animación detenida la mezcla nunca termina y el conductor se
		# quedaba a medio levantar, con la cabeza afuera del techo
		animator.play(_clips["Sitting"], 0.0)
		animator.seek(seated_time, true)
		animator.speed_scale = 0.0
		_active_animation = _clips["Sitting"]
	if driving_pose != null:
		driving_pose.holding = true
	_follow_seat()


func _measure_seated_hip() -> void:
	var skeletons := visual.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty() or not _clips.has("Sitting"):
		return
	var skeleton := skeletons[0] as Skeleton3D
	var hips := skeleton.find_bone("Hips")
	if hips < 0:
		return
	animator.play(_clips["Sitting"])
	animator.seek(seated_time, true)
	var hip_world := skeleton.global_transform * skeleton.get_bone_global_pose(hips).origin
	_seated_hip = visual.global_basis.inverse() * (hip_world - visual.global_position)
	var head := skeleton.find_bone("Head")
	if head >= 0:
		var head_world := skeleton.global_transform * skeleton.get_bone_global_pose(head).origin
		_seated_head = visual.global_basis.inverse() * (head_world - visual.global_position)
	animator.play(_clips["Idle"] if _clips.has("Idle") else _clips["Sitting"])
	_active_animation = &""


## Dónde van los pies (la raíz del personaje), en el espacio del coche, para que la cadera quede en el asiento del conductor
func seat_root(car: Node3D) -> Vector3:
	var seat := cabin(car)
	return seat.hip - Basis(Vector3.RIGHT, seat.recline) * _seated_hip


## Cadera y centro del volante del conductor en el espacio del coche.
## Se toman de las piezas del modelo cuando las trae (Steering, Asiento izquierdo); si no, de su tamaño.
static var _cabins: Dictionary = {}

func cabin(car: Node3D) -> Dictionary:
	var key: String = car.definition.resource_path
	if _cabins.has(key):
		return _cabins[key]
	var size: Vector3 = car.definition.collision_size
	var hip := Vector3(-size.x * 0.19, clampf(size.y * 0.25, 0.25, 0.62), size.z * 0.02)
	var wheel := Vector3.INF
	# Se mide en el marco de la carrocería para que un coche inclinado o hundido no desplace el asiento
	var to_car := _body_inverse(car)
	for part: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		var center := to_car * (part.global_transform * part.get_aabb().get_center())
		if String(part.name).begins_with("Steering"):
			wheel = center
			hip = center + Vector3(0.0, -0.52, 0.46)
			break
		if String(part.name) == "Asiento izquierdo":
			hip = Vector3(center.x, center.y - part.get_aabb().size.y * 0.3, center.z + 0.05)
	var wheel_from_model := wheel != Vector3.INF
	if not wheel_from_model:
		wheel = hip + Vector3(0.0, 0.52, -0.46)
	# En los coches bajos la cabeza del conductor salía por el techo. Primero se recarga más el
	# respaldo, hasta 0.55 rad; si no alcanza baja la cadera hasta 12 cm sobre el piso de la
	# cabina, y si aún falta se recarga hasta 0.85 rad, como en un coche de carreras, y baja hasta
	# casi el piso. Entre la coronilla y el techo quedan 6 cm
	var tris := _roof_triangles(car, hip)
	var lean := RECLINE
	var fits := func(r: float) -> bool:
		var top := hip + Basis(Vector3.RIGHT, r) * (_seated_head - _seated_hip)
		var roof := _roof_at(tris, top, hip.y + 0.3)
		return roof == -INF or top.y + HEAD_TOP <= roof - 0.06
	while not fits.call(lean) and lean < 0.55:
		lean += 0.025
	if not fits.call(lean):
		var floor_y := _floor_under(car, hip)
		var head := hip + Basis(Vector3.RIGHT, lean) * (_seated_head - _seated_hip)
		var roof := _roof_at(tris, head, hip.y + 0.3)
		var lower := minf(head.y + HEAD_TOP - (roof - 0.06), hip.y - maxf(0.12, floor_y + 0.12))
		if lower > 0.0:
			hip.y -= lower
			if not wheel_from_model:
				wheel.y -= lower
		while not fits.call(lean) and lean < 0.85:
			lean += 0.025
		# Muy recargado, las piernas suben: la cadera ya puede ir casi sobre el piso
		if not fits.call(lean):
			head = hip + Basis(Vector3.RIGHT, lean) * (_seated_head - _seated_hip)
			roof = _roof_at(tris, head, hip.y + 0.3)
			lower = minf(head.y + HEAD_TOP - (roof - 0.06), hip.y - maxf(0.1, floor_y + 0.02))
			if lower > 0.0:
				hip.y -= lower
				if not wheel_from_model:
					wheel.y -= lower
	_cabins[key] = {"hip": hip, "wheel": wheel, "recline": lean}
	return _cabins[key]


static func _body_inverse(car: Node3D) -> Transform3D:
	var frame: Transform3D = car.seat_frame() if car.has_method("seat_frame") else car.global_transform
	return frame.affine_inverse()


## Triángulos de la carrocería que pueden ser techo sobre el conductor (espacio del coche):
## los que quedan arriba de los hombros y a menos de 90 cm de la cadera en planta
func _roof_triangles(car: Node3D, hip: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	for part: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		if part.mesh == null:
			continue
		var to_car := _body_inverse(car) * part.global_transform
		var box := to_car * part.get_aabb()
		if box.end.y < hip.y + 0.3 or hip.x < box.position.x - 0.9 or hip.x > box.end.x + 0.9 or hip.z < box.position.z - 0.9 or hip.z > box.end.z + 0.9:
			continue
		var faces := part.mesh.get_faces()
		for k in range(0, faces.size(), 3):
			var a := to_car * faces[k]
			var b := to_car * faces[k + 1]
			var c := to_car * faces[k + 2]
			if maxf(a.y, maxf(b.y, c.y)) < hip.y + 0.3:
				continue
			if minf(a.x, minf(b.x, c.x)) > hip.x + 0.9 or maxf(a.x, maxf(b.x, c.x)) < hip.x - 0.9:
				continue
			if minf(a.z, minf(b.z, c.z)) > hip.z + 0.9 or maxf(a.z, maxf(b.z, c.z)) < hip.z - 0.9:
				continue
			out.append_array([a, b, c])
	return out


## Piso de la cabina bajo la cadera (espacio del coche): la superficie más alta debajo de ella
func _floor_under(car: Node3D, hip: Vector3) -> float:
	var best := -INF
	for part: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		if part.mesh == null:
			continue
		var to_car := _body_inverse(car) * part.global_transform
		var box := to_car * part.get_aabb()
		if hip.x < box.position.x or hip.x > box.end.x or hip.z < box.position.z or hip.z > box.end.z:
			continue
		var faces := part.mesh.get_faces()
		for k in range(0, faces.size(), 3):
			var hit := _height_in(Vector2(hip.x, hip.z + 0.35), to_car * faces[k], to_car * faces[k + 1], to_car * faces[k + 2])
			if hit < hip.y - 0.05 and hit > best:
				best = hit
	return best


## Altura del forro del techo sobre la cabeza, o -INF si no hay techo: la cara de afuera del
## techo menos 4 cm, en el punto más bajo de cinco alrededor de la cabeza, porque el techo baja
## hacia los lados
static func _roof_at(tris: PackedVector3Array, head: Vector3, floor_y: float) -> float:
	var lowest := INF
	for d: Vector2 in [Vector2.ZERO, Vector2(0.1, 0), Vector2(-0.1, 0), Vector2(0, 0.1), Vector2(0, -0.1)]:
		var sample := Vector2(head.x, head.z) + d
		var over := -INF
		for k in range(0, tris.size(), 3):
			var hit := _height_in(sample, tris[k], tris[k + 1], tris[k + 2])
			# El techo es la superficie más alta en ese punto; abajo pueden quedar cabeceras
			if hit > floor_y and hit > over:
				over = hit
		if over > -INF:
			lowest = minf(lowest, over - 0.04)
	return lowest if lowest < INF else -INF


## Altura del triángulo abc en el punto p de la planta, o NAN si p cae fuera
static func _height_in(p: Vector2, a: Vector3, b: Vector3, c: Vector3) -> float:
	var v0 := Vector2(b.x - a.x, b.z - a.z)
	var v1 := Vector2(c.x - a.x, c.z - a.z)
	var v2 := Vector2(p.x - a.x, p.y - a.z)
	var den := v0.x * v1.y - v1.x * v0.y
	if absf(den) < 1e-9:
		return NAN
	var u := (v2.x * v1.y - v1.x * v2.y) / den
	var v := (v0.x * v2.y - v2.x * v0.y) / den
	if u < 0.0 or v < 0.0 or u + v > 1.0:
		return NAN
	return a.y + u * (b.y - a.y) + v * (c.y - a.y)


func _process(_delta: float) -> void:
	if riding != null:
		if is_instance_valid(riding):
			_follow_seat()
		else:
			_stop_riding()


func _follow_seat() -> void:
	var seat: Transform3D = riding.seat_frame_interpolated() if riding.has_method("seat_frame_interpolated") else riding.get_global_transform_interpolated()
	var recline: float = cabin(riding).recline
	var lean := seat.basis.orthonormalized() * Basis(Vector3.RIGHT, recline)
	visual.global_basis = lean
	global_position = seat * (_ride_offset + Basis(Vector3.RIGHT, recline) * _seated_hip) - lean * _seated_hip
	if driving_pose != null:
		driving_pose.wheel = seat * cabin(riding).wheel
		driving_pose.wheel_basis = seat.basis.orthonormalized()
		driving_pose.steer = -float(riding.get("_steering")) * 1.1
		driving_pose.free_right = weapons.arm_pose != null and weapons.arm_pose.holds_right_arm()
		driving_pose.free_left = weapons.arm_pose != null and weapons.arm_pose.holds_left_arm()


func _stop_riding() -> void:
	riding = null
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	if driving_pose != null:
		driving_pose.holding = false
	visual.rotation = Vector3(0.0, visual.rotation.y, 0.0)


## Para animaciones guiadas desde fuera (subir y bajar del coche): sin física ni colisiones
func begin_scripted() -> void:
	_stop_riding()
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


func has_clip(suffix: String) -> bool:
	return _clips.has(suffix)


func clip_length(suffix: String) -> float:
	return animator.get_animation(_clips[suffix]).length if _clips.has(suffix) else 1.0


func stand_at(exit_position: Vector3) -> void:
	_stop_riding()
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
