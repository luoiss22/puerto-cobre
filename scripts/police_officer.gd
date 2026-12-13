class_name PoliceOfficer
extends CharacterBody3D

## Agente a pie: corre hacia el jugador, dispara si tiene estrellas suficientes e intenta arrestarlo

const MODEL: PackedScene = preload("res://assets/models/pedestrian.glb")
const MATERIAL: ShaderMaterial = preload("res://assets/models/pedestrian_material.tres")
const UNIFORMS := {
	"policia": [Color("1f2d4d"), Color("9db3d6"), Color("1f2d4d")],
	"swat": [Color("15171a"), Color("2a2d33"), Color("15171a")],
	"ejercito": [Color("4a5534"), Color("5f6a44"), Color("3f472d")],
}
const SPEEDS := {"policia": 5.4, "swat": 5.8, "ejercito": 5.6}

var health: float = 100.0
var _arm_pose: WeaponArmPose
var _hit_push: Vector3 = Vector3.ZERO
var kind: String = "policia"
var target: Node3D
var wanted: WantedSystem
var is_down: bool = false
var down_time: float = 0.0
var shooting: bool = false
var _model: Node3D
var _animator: AnimationPlayer
var _clips: Dictionary = {}
var _walk_ref := 4.3
var _run_ref := 7.0
var _hit_pose: Node
const UAL_LIBRARY := "res://assets/animations/ual_peaton.res"
var _active: StringName
var _fire_timer: float = 1.0
var _sight := PhysicsRayQueryParameters3D.new()
var _sight_timer: float = 0.0
var _can_see: bool = false
var _check_timer: float = 0.7
var _last_position: Vector3
var _detour_time: float = 0.0
var _detour: Vector3
var home_patrol: DriveableCar
var returning: bool = false
## Agente de barricada: espera en su puesto hasta que el jugador se acerca
var guarding: bool = false
var _agent: NavigationAgent3D
var _navigation: CityNavigation
var _safe_velocity: Vector3
var _path_timer: float = 0.0
var _flank_angle: float = 0.0
var _combat_time: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	health = Ajustes.num("disparos", kind + "_vida")
	collision_layer = 4
	collision_mask = 7
	platform_floor_layers = 0
	floor_constant_speed = true
	floor_snap_length = 0.25
	var shape := CapsuleShape3D.new()
	shape.height = 1.95
	shape.radius = 0.3
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.975
	add_child(collider)
	_model = MODEL.instantiate() as Node3D
	add_child(_model)
	var colors: Array = UNIFORMS.get(kind, UNIFORMS["policia"])
	for instance: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		instance.material_override = MATERIAL
		instance.set_instance_shader_parameter("jacket_color", colors[0])
		instance.set_instance_shader_parameter("shirt_color", colors[1])
		instance.set_instance_shader_parameter("pants_color", colors[2])
	_arm_pose = WeaponArmPose.attach(_model)
	if _arm_pose != null:
		var attachment := BoneAttachment3D.new()
		attachment.bone_name = "MiddleHand.R"
		_arm_pose.get_skeleton().add_child(attachment)
		var weapon := WeaponArmPose.make_weapon("pistola" if kind == "policia" else "rifle")
		attachment.add_child(weapon)
		weapon.scale = Vector3.ONE / _arm_pose.get_skeleton().global_basis.get_scale().abs()
	_animator = _model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	for clip in _animator.get_animation_list():
		for suffix in ["Idle", "Walk", "Run", "Death"]:
			if String(clip).ends_with("Man_" + suffix):
				_clips[suffix] = clip
				_animator.get_animation(clip).loop_mode = Animation.LOOP_NONE if suffix == "Death" else Animation.LOOP_LINEAR
	if ResourceLoader.exists(UAL_LIBRARY):
		# Clips de la Universal Animation Library (Quaternius, CC0) pasados a este esqueleto
		_animator.add_animation_library("ual", load(UAL_LIBRARY))
		_clips = {"Idle": &"ual/Idle", "Walk": &"ual/Walk", "Run": &"ual/Jog_Fwd", "Death": &"ual/Death01", "Aim": &"ual/Pistol_Idle"}
		_walk_ref = 2.81
		_run_ref = 7.17
		if _arm_pose != null:
			_hit_pose = preload("res://scripts/punch_pose.gd").new()
			_arm_pose.get_skeleton().add_child(_hit_pose)
			_hit_pose.configure(_animator.get_animation(&"ual/Hit_Chest"))
	_sight.collision_mask = 3
	_fire_timer = randf_range(0.6, 1.6)
	_last_position = global_position
	add_to_group("police_officers")
	reset_physics_interpolation()
	_play("Idle")
	_flank_angle = float(get_tree().get_nodes_in_group("police_officers").size()) * 2.399963
	_combat_time = randf_range(0.0, 5.0)
	_navigation = get_tree().get_first_node_in_group("city_navigation") as CityNavigation
	_agent = NavigationAgent3D.new()
	_agent.radius = 0.4
	_agent.height = 1.95
	_agent.max_speed = 6.0
	_agent.neighbor_distance = 6.0
	_agent.time_horizon_agents = 0.6
	_agent.path_desired_distance = 0.65
	_agent.target_desired_distance = 0.6
	_agent.path_height_offset = 0.25
	_agent.velocity_computed.connect(func(safe: Vector3) -> void: _safe_velocity = safe)
	add_child(_agent)


func _physics_process(delta: float) -> void:
	velocity.y = -0.5 if is_on_floor() else velocity.y - 18.0 * delta
	if _arm_pose != null:
		_arm_pose.aiming = shooting and not is_down
		if is_instance_valid(target):
			_arm_pose.target_position = target.global_position + Vector3.UP
	if is_down:
		down_time += delta
		velocity.x = move_toward(velocity.x, 0.0, 9.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 9.0 * delta)
		move_and_slide()
		return
	if guarding and is_instance_valid(target) and wanted != null and wanted.stars > 0:
		if global_position.distance_to(target.global_position) > Ajustes.num("policia", "distancia_volver_patrulla"):
			_agent.velocity = Vector3.ZERO
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
			move_and_slide()
			_play("Idle")
			return
		guarding = false
	if not is_instance_valid(target) or wanted == null or wanted.stars == 0:
		returning = true
	if is_instance_valid(target) and target is DriveableCar and global_position.distance_to(target.global_position) > Ajustes.num("policia", "distancia_volver_patrulla"):
		returning = true
	if returning:
		shooting = false
		if is_instance_valid(home_patrol) and not home_patrol.is_destroyed and home_patrol.police_kind != "":
			if global_position.distance_to(home_patrol.global_position) < 3.4:
				queue_free()
				return
			_move_toward(home_patrol.global_position, delta)
		else:
			_agent.velocity = Vector3.ZERO
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
			move_and_slide()
			_play("Idle")
		return
	var on_foot := target is PlayerController
	var aim := target.global_position + Vector3.UP * (1.1 if on_foot else 0.8)
	var flat := target.global_position - global_position
	flat.y = 0.0
	var distance := flat.length()
	_sight_timer -= delta
	if _sight_timer <= 0.0:
		_sight_timer = 0.2
		_can_see = _line_of_sight(aim)
	var reach := Ajustes.num("disparos", "alcance")
	shooting = wanted.stars >= Ajustes.entero("policia", "disparan_desde") and _can_see and distance < reach
	_combat_time += delta
	var can_shoot := wanted.stars >= Ajustes.entero("policia", "disparan_desde")
	var radius := Ajustes.num("policia", "distancia_tiro_" + kind) if can_shoot else 0.8
	radius = minf(radius, reach * 0.8)
	if shooting and fmod(_combat_time, 5.0) < 1.8:
		_flank_angle += delta * (0.28 if get_instance_id() % 2 == 0 else -0.28)
	var radial := Vector3(cos(_flank_angle), 0.0, sin(_flank_angle))
	var goal := target.global_position + radial * radius
	if not _can_see:
		goal = target.global_position
	if health < Ajustes.num("disparos", kind + "_vida") * 0.35 and is_instance_valid(home_patrol) and not home_patrol.is_destroyed and global_position.distance_to(home_patrol.global_position) < 18.0:
		var away := home_patrol.global_position - target.global_position
		away.y = 0.0
		goal = home_patrol.global_position + away.normalized() * 3.3
	_move_toward(goal, delta)
	if shooting:
		rotation.y = lerp_angle(rotation.y, atan2(-flat.x, -flat.z), 1.0 - exp(-10.0 * delta))
	if shooting:
		_fire_timer -= delta
		if _fire_timer <= 0.0:
			_fire_timer = Ajustes.num("disparos", kind + "_cadencia") * randf_range(0.85, 1.25)
			var muzzle := global_position + Vector3.UP * 1.35 + (-global_basis.z) * 0.45
			wanted.fire(muzzle, aim, Ajustes.num("disparos", kind + "_danio"), Ajustes.num("disparos", kind + "_precision"))


func _move_toward(goal: Vector3, delta: float) -> void:
	var offset := goal - global_position
	offset.y = 0.0
	var direction := offset.normalized() if offset.length() > 0.65 else Vector3.ZERO
	var navigable := is_instance_valid(_navigation) and _navigation.is_ready
	if navigable:
		_agent.avoidance_enabled = true
		_path_timer -= delta
		if _path_timer <= 0.0:
			_path_timer = 0.3
			_agent.target_position = goal
		var next := _agent.get_next_path_position() - global_position
		next.y = 0.0
		direction = next.normalized() if not _agent.is_navigation_finished() else Vector3.ZERO
	else:
		# Movimiento anterior mientras se hornea la ciudad
		if _detour_time > 0.0:
			_detour_time -= delta
			direction = (_detour + direction * 0.3).normalized()
		_check_timer -= delta
		if _check_timer <= 0.0:
			_check_timer = 0.7
			if global_position.distance_to(_last_position) < 0.5 and _detour_time <= 0.0:
				_detour = direction.rotated(Vector3.UP, PI * 0.5 * (1.0 if randf() < 0.5 else -1.0))
				_detour_time = 1.1
			_last_position = global_position
	var speed: float = SPEEDS.get(kind, 5.4)
	var desired := direction * speed
	if _hit_push.length_squared() > 0.1:
		desired += _hit_push
		_hit_push = _hit_push.move_toward(Vector3.ZERO, delta * 15.0)
	if navigable:
		_agent.velocity = desired
		desired = _safe_velocity
	velocity.x = move_toward(velocity.x, desired.x, 30.0 * delta)
	velocity.z = move_toward(velocity.z, desired.z, 30.0 * delta)
	move_and_slide()
	if direction.length_squared() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), 1.0 - exp(-10.0 * delta))
	var horizontal := Vector2(velocity.x, velocity.z).length()
	if _hit_pose != null and _hit_pose.progress >= 0.0:
		_hit_pose.progress += delta / 0.45
		if _hit_pose.progress >= 1.0:
			_hit_pose.progress = -1.0
	# El clip sigue la velocidad real para que los pies no patinen (mismas referencias que el jugador)
	if horizontal > 3.0:
		_play("Run")
		_animator.speed_scale = clampf(horizontal / _run_ref, 0.6, 1.4)
	elif horizontal > 0.3:
		_play("Walk")
		_animator.speed_scale = clampf(horizontal / _walk_ref, 0.4, 1.8)
	else:
		_play("Aim" if shooting and _clips.has("Aim") else "Idle")
		_animator.speed_scale = 1.0


func _line_of_sight(aim: Vector3) -> bool:
	_sight.from = global_position + Vector3.UP * 1.5
	_sight.to = aim
	var excluded: Array[RID] = [get_rid()]
	if target is CollisionObject3D:
		excluded.append((target as CollisionObject3D).get_rid())
	_sight.exclude = excluded
	return get_world_3d().direct_space_state.intersect_ray(_sight).is_empty()


func apply_damage(amount: float, by_player: bool = false, push: Vector3 = Vector3.ZERO, _melee: bool = false) -> void:
	if is_down or amount <= 0.0:
		return
	health = maxf(0.0, health - amount)
	_hit_push = push
	if _hit_pose != null and health > 0.0:
		_hit_pose.progress = 0.0
	if health <= 0.0:
		knock_down(push)
	if by_player:
		Eventos.crimen.emit("matar_policia" if is_down else "herir_policia", global_position)


func knock_down(push: Vector3) -> void:
	if is_down:
		return
	is_down = true
	_agent.avoidance_enabled = false
	health = 0.0
	if _arm_pose != null:
		_arm_pose.aiming = false
	if _hit_pose != null:
		_hit_pose.progress = -1.0
	shooting = false
	down_time = 0.0
	collision_layer = 0
	collision_mask = 1
	velocity = Vector3(push.x, 0.0, push.z) * 0.5 + Vector3.UP * 3.5
	if _clips.has("Death"):
		_animator.speed_scale = 1.0
		_play("Death")
	else:
		_model.rotation.x = -PI * 0.5


func _play(suffix: String) -> void:
	if not _clips.has(suffix):
		return
	var clip: StringName = _clips[suffix]
	if clip != _active:
		_animator.play(clip, 0.15)
		_active = clip
