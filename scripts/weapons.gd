class_name WeaponInventory
extends Node3D

const IDS: Array[String] = ["punos", "pistola", "subfusil", "escopeta", "rifle"]
const TITLES := {"punos": "PUÑOS", "pistola": "PISTOLA", "subfusil": "SUBFUSIL", "escopeta": "ESCOPETA", "rifle": "RIFLE"}
const SHOT_MASK := 1 | 2 | 4 | 16
## Máxima extensión del puño, medida en ual_luis.res: jab al 25 %, cross (segundo golpe) al 37.5 %
const PUNCH_CONTACT := 0.25
const CROSS_CONTACT := 0.375
const PUNCH_BUFFER := 0.14
const MELEE_LOCK_RANGE := 5.0

var player: PlayerController
var camera: Camera3D
var wanted: WantedSystem
var vehicle: DriveableCar
var selected: String = "punos"
var ammo: Dictionary[String, int] = {}
var aiming: bool = false
var targeting: bool = false
var auto_target: Node3D
var arm_pose: WeaponArmPose
var _attachment: BoneAttachment3D
var _weapon_model: Node3D
var _model_id := ""
var _cooldown: float = 0.0
var _pose_time: float = 0.0
var _crime_cooldown: float = 0.0
var _target_timer: float = 0.0
var _shot_players: Array[AudioStreamPlayer3D] = []
var _hit_audio: AudioStreamPlayer
var _manual_aim := false
var punch_progress := -1.0
var combo_step := 0
var _combo_window := 0.0
var _punch_pending := 0.0
var _punch_duration := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	player = get_parent() as PlayerController
	arm_pose = WeaponArmPose.attach(player.visual)
	if arm_pose != null:
		_attachment = BoneAttachment3D.new()
		_attachment.bone_name = "MiddleHand.R"
		arm_pose.get_skeleton().add_child(_attachment)
	reset_loadout()


func stat(id: String, key: String) -> float:
	return Ajustes.num("armas", id + "_" + key)


func reset_loadout() -> void:
	ammo.clear()
	ammo["punos"] = 0
	ammo["pistola"] = int(stat("pistola", "municion_inicial"))
	selected = "punos"
	_cancel_punch()
	_cooldown = 0.0
	_pose_time = 0.0
	aiming = false
	targeting = false
	_manual_aim = false
	auto_target = null
	_refresh_model()


func collect(kind: String) -> bool:
	if kind == "municion":
		var changed := _add_ammo("pistola")
		if selected != "pistola" and selected != "punos":
			changed = _add_ammo(selected) or changed
		return changed
	if kind not in IDS or kind == "punos":
		return false
	var owned := ammo.has(kind)
	if not owned:
		ammo[kind] = 0
	var changed := _add_ammo(kind)
	if not owned and selected != "punos":
		select_weapon(kind)
	return changed or not owned


func _add_ammo(id: String) -> bool:
	var previous: int = ammo.get(id, 0)
	ammo[id] = mini(int(stat(id, "municion_maxima")), previous + int(stat(id, "municion_inicial")))
	return ammo[id] > previous


func select_weapon(id: String) -> void:
	if ammo.has(id) and id != selected:
		_cancel_punch()
		selected = id
		_pose_time = 0.0
		auto_target = null
		_target_timer = 0.0
		_refresh_model()


func cycle_weapon(step: int) -> void:
	var index := IDS.find(selected)
	for offset in range(1, IDS.size() + 1):
		var id := IDS[posmod(index + offset * step, IDS.size())]
		if ammo.has(id):
			select_weapon(id)
			return


func active_weapon() -> String:
	if vehicle == null and punch_progress >= 0.0:
		return "punos"
	if vehicle != null and selected not in ["pistola", "subfusil"]:
		return "pistola"
	return selected


func ammo_text() -> String:
	var id := active_weapon()
	if id == "punos" or bool(Ajustes.valor("armas", "municion_infinita")):
		return "∞"
	return str(ammo.get(id, 0))


func holding_pose() -> bool:
	if active_weapon() == "punos":
		return targeting and is_instance_valid(auto_target)
	return vehicle == null and (aiming or targeting or _pose_time > 0.0) and not player.is_dead and not player.controls_locked


func zoom_enabled() -> bool:
	return (aiming or targeting) and active_weapon() != "punos"


func update_combat(delta: float, current_vehicle: DriveableCar, enabled: bool) -> void:
	vehicle = current_vehicle
	_cooldown = maxf(0.0, _cooldown - delta)
	_crime_cooldown = maxf(0.0, _crime_cooldown - delta)
	_pose_time = maxf(0.0, _pose_time - delta)
	var allowed := enabled and _can_fire()
	var target_held := allowed and vehicle == null and Input.is_action_pressed("target")
	if not target_held:
		_manual_aim = false
	elif Input.is_action_just_pressed("dpad_down"):
		_manual_aim = not _manual_aim
	var was_targeting := targeting
	if allowed:
		for index in IDS.size():
			if Input.is_action_just_pressed("weapon_" + str(index + 1)):
				select_weapon(IDS[index])
	_update_punch(delta, allowed and vehicle == null)
	# Desde el coche también se apunta libre con el clic derecho: el brazo sale por la ventana
	aiming = allowed and active_weapon() != "punos" and (Input.is_action_pressed("free_aim") or (vehicle == null and target_held and (_manual_aim or Input.is_action_pressed("camera_look"))))
	targeting = target_held and not aiming
	if targeting != was_targeting:
		auto_target = null
		_target_timer = 0.0
	if allowed:
		if Input.is_action_just_pressed("weapon_next") and (vehicle == null or not Input.is_action_just_pressed("radio_next")):
			if targeting:
				_cycle_target(1)
			else:
				cycle_weapon(1)
		if Input.is_action_just_pressed("weapon_previous") and (vehicle == null or not Input.is_action_just_pressed("radio_previous")):
			if targeting:
				_cycle_target(-1)
			else:
				cycle_weapon(-1)
	_target_timer -= delta
	if not allowed or aiming or not _target_visible(auto_target):
		auto_target = null
	if allowed and not aiming and _target_timer <= 0.0 and (not targeting or auto_target == null):
		_target_timer = 0.1
		auto_target = find_target()
	var attacking := Input.is_action_pressed("fire") or Input.is_action_just_pressed("fire")
	if allowed and attacking and _punch_pending <= 0.0 and active_weapon() != "punos":
		try_fire()
	if arm_pose != null:
		arm_pose.weapon = active_weapon() if allowed or vehicle != null else "punos"
		arm_pose.in_vehicle = vehicle != null
		if vehicle != null:
			# Lado de la ventana del conductor: depende de dónde quedó el volante en cada modelo
			var seat_side := signf(vehicle.to_local(player.global_position + player.visual.global_basis.y * 0.9).x)
			arm_pose.vehicle_left = vehicle.global_basis.x * (seat_side if seat_side != 0.0 else -1.0)
		arm_pose.body_forward = -player.visual.global_basis.z
		var car_target := vehicle != null and auto_target != null and _pose_time > 0.0
		arm_pose.aiming = allowed and active_weapon() != "punos" and (aiming or (targeting and vehicle == null) or _pose_time > 0.0)
		if vehicle != null and not aiming and not car_target:
			# Sin blanco, el brazo apunta hacia donde mira la cámara
			arm_pose.target_position = camera_aim(stat(active_weapon(), "alcance"))
		if arm_pose.aiming and aiming:
			arm_pose.target_position = camera_aim(stat(active_weapon(), "alcance"))
		elif arm_pose.aiming and targeting:
			arm_pose.target_position = target_point(auto_target) if auto_target != null else camera_aim(stat(active_weapon(), "alcance"))
	_sync_model()
	if allowed and vehicle == null and (aiming or targeting or _pose_time > 0.0):
		var direction := -camera.global_basis.z
		if targeting and auto_target != null:
			direction = target_point(auto_target) - player.global_position
		elif active_weapon() == "punos":
			return
		elif not aiming and arm_pose != null:
			direction = arm_pose.target_position - player.global_position
		direction.y = 0.0
		if direction.length_squared() > 0.01:
			player.visual.rotation.y = lerp_angle(player.visual.rotation.y, atan2(-direction.x, -direction.z), 1.0 - exp(-22.0 * delta))


func _can_fire() -> bool:
	return not get_tree().paused and not player.controls_locked and not player.is_dead and not player.nado.activo and not player.nado.escalera.activa and camera != null


## El punto opcional permite dirigir el mismo disparo hitscan desde herramientas headless
func try_fire(aim_point: Variant = null) -> bool:
	if not _can_fire() or _cooldown > 0.0:
		return false
	var id := active_weapon()
	if id == "punos":
		if punch_progress >= 0.0 or vehicle != null:
			return false
		_start_punch()
		return true
	var infinite := bool(Ajustes.valor("armas", "municion_infinita"))
	if not infinite and int(ammo.get(id, 0)) <= 0:
		return false
	_cooldown = maxf(0.04, stat(id, "cadencia"))
	_pose_time = 0.28
	if not infinite:
		ammo[id] -= 1
	var origin := muzzle_position()
	var destination: Vector3
	if aim_point is Vector3:
		destination = aim_point
	elif aiming:
		destination = camera_aim(stat(id, "alcance"))
	else:
		if not targeting or not _target_visible(auto_target):
			auto_target = find_target()
		destination = target_point(auto_target) if auto_target != null else camera_aim(stat(id, "alcance"))
	if arm_pose != null:
		arm_pose.target_position = destination
	var forward := (destination - origin).normalized()
	if forward.is_zero_approx():
		forward = -camera.global_basis.z
	var basis := Basis.looking_at(forward, Vector3.RIGHT if absf(forward.y) > 0.98 else Vector3.UP)
	var pellets := maxi(1, int(stat(id, "perdigones"))) if id == "escopeta" else 1
	for pellet in pellets:
		var angle := randf() * TAU
		var radius := tan(deg_to_rad(stat(id, "dispersion"))) * sqrt(randf())
		var direction := (forward + basis.x * cos(angle) * radius + basis.y * sin(angle) * radius).normalized()
		var hit := _ray(origin, origin + direction * stat(id, "alcance"))
		var end: Vector3 = hit.get("position", origin + direction * stat(id, "alcance"))
		Effects.tracer(get_tree().current_scene, origin, end)
		if not hit.is_empty():
			_damage(hit["collider"], stat(id, "danio"), direction * 3.0, false)
	Sonidos.play_shot(self, origin, _shot_players, id)
	_nearby_crime(origin)
	Eventos.disparo.emit(origin, true)
	return true


func muzzle_position() -> Vector3:
	if vehicle != null:
		# Si el brazo ya está fuera de la ventana, la bala sale de la pistola
		if arm_pose != null and (arm_pose.holds_right_arm() or arm_pose.holds_left_arm()) and _attachment != null:
			return _attachment.global_position + (arm_pose.target_position - _attachment.global_position).normalized() * 0.3
		return vehicle.global_position + Vector3.UP * 1.4
	return player.global_position + Vector3.UP * 1.4 + player.visual.global_basis.x * 0.22


func camera_aim(reach: float) -> Vector3:
	var center := camera.get_viewport().get_visible_rect().size * 0.5
	var origin := camera.project_ray_origin(center)
	var end := origin + camera.project_ray_normal(center) * (reach + origin.distance_to(muzzle_position()))
	return _ray(origin, end).get("position", end)


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, SHOT_MASK)
	var excluded: Array[RID] = [player.get_rid()]
	if is_instance_valid(vehicle):
		excluded.append(vehicle.get_rid())
	query.exclude = excluded
	return player.get_world_3d().direct_space_state.intersect_ray(query)


func _hit_owner(collider: Object) -> Node3D:
	if collider is StaticBody3D and collider.get_parent() is PoliceHelicopter:
		return collider.get_parent() as PoliceHelicopter
	return collider as Node3D


func _valid_target(candidate: Node3D) -> bool:
	if not is_instance_valid(candidate) or candidate.is_queued_for_deletion():
		return false
	if candidate is PoliceOfficer or candidate is Pedestrian:
		return not candidate.is_down
	if active_weapon() == "punos":
		return false
	if candidate is PoliceHelicopter:
		return not candidate.leaving
	if candidate is DriveableCar:
		return candidate != vehicle and not candidate.is_destroyed and candidate.police_kind != ""
	return false


func target_point(candidate: Node3D) -> Vector3:
	return candidate.global_position + Vector3.UP * (1.15 if candidate is PoliceOfficer or candidate is Pedestrian else 0.8 if candidate is DriveableCar else 0.0)


func _target_visible(candidate: Node3D) -> bool:
	if not _valid_target(candidate):
		return false
	var origin := muzzle_position()
	var point := target_point(candidate)
	var reach := _target_range()
	if origin.distance_to(point) > reach:
		return false
	var hit := _ray(origin, point)
	return hit.is_empty() or _hit_owner(hit["collider"]) == candidate


func _cycle_target(step: int) -> void:
	var candidates: Array[Node3D] = []
	for group in ["police_officers", "police_helis", "police_cars", "pedestrians"]:
		for node in get_tree().get_nodes_in_group(group):
			var candidate := node as Node3D
			if _target_visible(candidate) and camera.is_position_in_frustum(target_point(candidate)):
				candidates.append(candidate)
	if candidates.is_empty():
		return
	candidates.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		var left := camera.to_local(target_point(a))
		var right := camera.to_local(target_point(b))
		return atan2(left.x, -left.z) < atan2(right.x, -right.z))
	var index := candidates.find(auto_target)
	if index < 0:
		auto_target = candidates[0] if step > 0 else candidates[-1]
	else:
		auto_target = candidates[posmod(index + step, candidates.size())]
	_target_timer = 0.1


func _target_range() -> float:
	if active_weapon() == "punos" and targeting:
		return MELEE_LOCK_RANGE
	return minf(stat(active_weapon(), "alcance"), 40.0 if vehicle != null else 45.0 if targeting else 35.0)


func find_target() -> Node3D:
	if active_weapon() == "punos" and not targeting:
		return null
	if vehicle == null and not targeting and not bool(Ajustes.valor("armas", "apuntado_automatico")):
		return null
	var origin := muzzle_position()
	var reach := _target_range()
	var nearest: Node3D
	var distance := reach
	for group in ["police_officers", "police_helis", "police_cars", "pedestrians"]:
		for node in get_tree().get_nodes_in_group(group):
			var candidate := node as Node3D
			if not _valid_target(candidate):
				continue
			var point := target_point(candidate)
			var offset := point - origin
			if offset.length() > distance:
				continue
			if vehicle == null and (-camera.global_basis.z).dot(offset.normalized()) < cos(deg_to_rad(55.0 if targeting else 25.0)):
				continue
			if vehicle == null and not camera.is_position_in_frustum(point):
				continue
			var hit := _ray(origin, point)
			if not hit.is_empty() and _hit_owner(hit["collider"]) != candidate:
				continue
			nearest = candidate
			distance = offset.length()
		if nearest != null and vehicle == null and active_weapon() != "punos":
			return nearest
	return nearest


func _damage(collider: Object, amount: float, push: Vector3, melee: bool) -> void:
	var victim := _hit_owner(collider)
	if victim is PoliceOfficer or victim is Pedestrian:
		victim.apply_damage(amount, true, push, melee)
	elif victim is DriveableCar or victim is PoliceHelicopter:
		victim.apply_damage(amount, true)
	elif victim is StaticBody3D and victim.is_in_group("breakable_props") and not melee:
		victim.call("knock", push, 5.0 + amount * 0.05)


func _cancel_punch() -> void:
	combo_step = 0
	_combo_window = 0.0
	punch_progress = -1.0
	_punch_pending = 0.0
	if is_instance_valid(_weapon_model):
		_weapon_model.show()


func _start_punch() -> void:
	_punch_pending = 0.0
	combo_step = combo_step % 3 + 1 if _combo_window > 0.0 else 1
	var pace := 0.78 if combo_step == 2 else 1.18 if combo_step == 3 else 1.0
	_cooldown = maxf(0.1, stat("punos", "cadencia") * pace)
	_combo_window = _cooldown + 0.36
	_punch_duration = _cooldown
	punch_progress = 0.0
	_pose_time = 0.0
	if is_instance_valid(_weapon_model):
		_weapon_model.hide()


func _update_punch(delta: float, allowed: bool) -> void:
	_combo_window = maxf(0.0, _combo_window - delta)
	if not allowed:
		if punch_progress >= 0.0 or _punch_pending > 0.0 or combo_step > 0:
			_cancel_punch()
		return
	if punch_progress >= 0.0:
		var previous := punch_progress
		punch_progress += delta / _punch_duration
		var contact := CROSS_CONTACT if combo_step == 2 else PUNCH_CONTACT
		if previous < contact and punch_progress >= contact:
			_punch()
		if punch_progress >= 1.0 or _cooldown <= 0.0:
			punch_progress = -1.0
			if is_instance_valid(_weapon_model):
				_weapon_model.show()
	_punch_pending = maxf(0.0, _punch_pending - delta)
	if Input.is_action_just_pressed("quick_punch") or (selected == "punos" and Input.is_action_just_pressed("fire")):
		_punch_pending = PUNCH_BUFFER
	var held := Input.is_action_pressed("quick_punch") or (selected == "punos" and Input.is_action_pressed("fire"))
	if (held or _punch_pending > 0.0) and _cooldown <= 0.0 and punch_progress < 0.0:
		_start_punch()


func _punch() -> void:
	var nearest: Node3D
	var distance := stat("punos", "alcance")
	var origin := player.global_position + Vector3.UP
	var forward := -player.visual.global_basis.z
	var locked := targeting and Input.is_action_pressed("target") and _valid_target(auto_target)
	for group in ["police_officers", "pedestrians"]:
		for node in get_tree().get_nodes_in_group(group):
			var victim := node as Node3D
			if victim.is_down or (locked and victim != auto_target):
				continue
			var offset := victim.global_position - player.global_position
			if offset.length() > distance or forward.dot(offset.normalized()) < 0.4:
				continue
			var hit := _ray(origin, victim.global_position + Vector3.UP)
			if not hit.is_empty() and hit["collider"] != victim:
				continue
			nearest = victim
			distance = offset.length()
	if nearest != null:
		var push := (nearest.global_position - player.global_position).normalized()
		var finisher := combo_step == 3
		_damage(nearest, stat("punos", "danio") * (1.35 if finisher else 1.0), push * (6.0 if finisher else 2.1), true)
		Eventos.alboroto.emit(nearest.global_position, 7.0)
		_hit_audio = Sonidos.play_hit(self, _hit_audio)


func _nearby_crime(origin: Vector3) -> void:
	if wanted == null or wanted.stars > 0 or _crime_cooldown > 0.0:
		return
	for group in ["police_officers", "police_cars", "police_helis"]:
		for node in get_tree().get_nodes_in_group(group):
			var candidate := node as Node3D
			if _valid_target(candidate) and candidate.global_position.distance_to(origin) < 40.0:
				_crime_cooldown = 4.0
				Eventos.crimen.emit("disparar_cerca_policia", origin)
				return


## En el coche se ve la pistola o el subfusil, y solo con el brazo fuera de la ventana
func _sync_model() -> void:
	if _attachment == null:
		return
	var id := selected if vehicle == null else active_weapon()
	if id != _model_id:
		_refresh_model(id)
	if not is_instance_valid(_weapon_model):
		return
	# El arma va en la mano que apunta: en el coche puede ser la izquierda
	var bone := "MiddleHand." + arm_pose.hand
	if _attachment.bone_name != bone:
		_attachment.bone_name = bone
	if vehicle != null:
		_weapon_model.visible = arm_pose.holds_right_arm() or arm_pose.holds_left_arm()
	elif punch_progress < 0.0:
		_weapon_model.visible = not player.nado.activo and not player.nado.escalera.activa


func _refresh_model(id: String = selected) -> void:
	_model_id = id
	if _weapon_model != null:
		_weapon_model.queue_free()
	if _attachment != null:
		_weapon_model = WeaponArmPose.make_weapon(id)
		_attachment.add_child(_weapon_model)
		_weapon_model.scale = Vector3.ONE / arm_pose.get_skeleton().global_basis.get_scale().abs()
