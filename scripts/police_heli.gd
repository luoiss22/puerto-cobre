class_name PoliceHelicopter
extends Node3D

## Helicóptero que vuela en círculos sobre el jugador, lo ilumina y dispara desde cierto número de estrellas

const Piezas := preload("res://scripts/heli_piezas.gd")
const MODEL: PackedScene = preload("res://assets/vehicles/heli/policia.glb")
const GROUND_LIGHT: Shader = preload("res://shaders/heli_ground_light.gdshader")

var target: Node3D
var wanted: WantedSystem
var leaving: bool = false
## Te perdió de vista y busca con el reflector donde te vio por última vez
var searching: bool = false
var health: float = 600.0
var falling: bool = false
var _hit_body: StaticBody3D
var orbit_angle: float = 0.0
var orbit_radius: float = 68.0
var altitude: float = 20.0
var _velocity: Vector3 = Vector3.ZERO
var _rotor: Node3D
var _tail_rotor: Node3D
var _spot: SpotLight3D
var _fire_timer: float = 2.0
var _flight_time: float = 0.0
var _navigation: Array[MeshInstance3D] = []
var _beam: MeshInstance3D
var _ground_light: MeshInstance3D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	health = Ajustes.num("helicopteros", "vida")
	_hit_body = StaticBody3D.new()
	_hit_body.collision_layer = 16
	_hit_body.collision_mask = 0
	add_child(_hit_body)
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.4, 2.4, 6.0)
	collider.shape = shape
	collider.position.z = -0.1
	_hit_body.add_child(collider)
	add_to_group("police_helis")
	Sonidos.start_loop(self, "helicoptero", 70.0)
	var model := MODEL.instantiate() as Node3D
	add_child(model)
	_rotor = model.find_child("MainRotor", true, false) as Node3D
	_tail_rotor = model.find_child("TailRotor", true, false) as Node3D
	Piezas.girar(_rotor, Piezas.disco(_rotor, false), 1.0)
	Piezas.girar(_tail_rotor, Piezas.disco(_tail_rotor, true), 1.0)
	Piezas.sentar(model, "policia", Piezas.ASIENTO_PILOTO)
	Piezas.sentar(model, "swat", Piezas.ASIENTO_COPILOTO)
	_build_lights()
	_spot = SpotLight3D.new()
	_spot.position = Vector3(0.0, -0.9, -1.6)
	_spot.spot_range = 75.0
	_spot.spot_angle = 12.0
	_spot.light_energy = 4.0
	_spot.light_color = Color(1.0, 0.97, 0.85)
	add_child(_spot)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	_flight_time += delta
	for index in range(_navigation.size()):
		_navigation[index].visible = fmod(_flight_time + float(index) * 0.18, 1.2) < 0.24
	_rotor.rotate_y(delta * 30.0)
	_tail_rotor.rotate_x(delta * 40.0)
	if falling:
		_fall(delta)
		return
	var has_target := is_instance_valid(target) and not leaving
	var goal: Vector3
	var center := global_position
	if has_target:
		center = target.global_position
		var forward := -wanted.camera.global_basis.z if wanted != null else -target.global_basis.z
		var motion := Vector3.ZERO
		if target is CharacterBody3D:
			motion = (target as CharacterBody3D).velocity
		motion.y = 0.0
		# En persecución rápida alterna pasadas por delante del coche
		var lead := smoothstep(10.0, 24.0, motion.length()) * (0.65 + 0.35 * sin(_flight_time * 0.35))
		forward = forward.lerp(motion.normalized(), lead)
		forward.y = 0.0
		var bearing := atan2(forward.z, forward.x)
		var separation := absf(angle_difference(orbit_angle, bearing))
		# Observa despacio desde el frente y completa más rápido el tramo trasero
		orbit_angle += delta * lerpf(0.045, 0.65, smoothstep(0.55, 0.85, separation))
		if searching:
			# Vuelta lenta y cerrada sobre la zona donde te perdió
			orbit_angle += delta * 0.25
		var radius := orbit_radius * (0.5 if searching else 1.0)
		goal = center + Vector3(cos(orbit_angle) * radius, 0.0, sin(orbit_angle) * radius)
		goal += motion.limit_length(30.0) * lead * 0.6
		goal.y = maxf(center.y + altitude, _roof_height(goal) + 6.5)
	else:
		goal = global_position + Vector3(0.0, 12.0, -40.0)
	var desired := (goal - global_position).limit_length(Ajustes.num("helicopteros", "velocidad_maxima"))
	_velocity = _velocity.move_toward(desired, 16.0 * delta)
	global_position += _velocity * delta
	if has_target:
		# Comprueba también el trayecto próximo, antes de cruzar el borde de un techo
		var safe_height := maxf(_roof_height(global_position), _roof_height(global_position + _velocity * 0.8)) + 6.5
		if global_position.y < safe_height:
			global_position.y = safe_height
			_velocity.y = maxf(_velocity.y, 0.0)
	var look := (center - global_position) if has_target else _velocity
	look.y = 0.0
	if look.length() > 0.5:
		rotation.y = lerp_angle(rotation.y, atan2(-look.x, -look.z), 1.0 - exp(-2.5 * delta))
	var local_velocity := Basis(Vector3.UP, rotation.y).inverse() * _velocity
	rotation.x = lerpf(rotation.x, clampf(local_velocity.z * 0.012, -0.3, 0.3), 1.0 - exp(-3.0 * delta))
	rotation.z = lerpf(rotation.z, clampf(-local_velocity.x * 0.015, -0.35, 0.35), 1.0 - exp(-3.0 * delta))
	_spot.visible = has_target
	_beam.visible = has_target
	_ground_light.visible = has_target
	if not has_target:
		return
	var target_point := target.global_position + Vector3.UP
	if searching:
		# El reflector barre el suelo alrededor del último avistamiento
		target_point += Vector3(cos(_flight_time * 0.9), 0.0, sin(_flight_time * 0.7)) * 18.0
	_update_searchlight(target_point)
	if searching or wanted == null or wanted.stars < Ajustes.entero("helicopteros", "disparan_desde"):
		return
	_fire_timer -= delta
	if _fire_timer > 0.0:
		return
	_fire_timer = Ajustes.num("helicopteros", "cadencia") * randf_range(0.8, 1.3)
	var muzzle := global_position + Vector3.DOWN * 1.4
	if muzzle.distance_to(target_point) < 80.0 and wanted.has_clear_shot(muzzle, target_point):
		wanted.fire(muzzle, target_point, Ajustes.num("helicopteros", "danio"), Ajustes.num("helicopteros", "precision"))


func apply_damage(amount: float, by_player: bool = false) -> void:
	if falling or amount <= 0.0:
		return
	health = maxf(0.0, health - amount)
	if health > 0.0:
		return
	falling = true
	leaving = true
	_spot.hide()
	_beam.hide()
	_ground_light.hide()
	if by_player:
		Eventos.crimen.emit("derribar_helicoptero", global_position)
	var smoke := CPUParticles3D.new()
	smoke.amount = 32
	smoke.lifetime = 2.5
	smoke.direction = Vector3.UP
	smoke.initial_velocity_min = 1.0
	smoke.initial_velocity_max = 3.0
	smoke.scale_amount_min = 0.8
	smoke.scale_amount_max = 2.0
	smoke.gravity = Vector3.UP
	var puff := SphereMesh.new()
	puff.radius = 0.5
	puff.height = 1.0
	puff.radial_segments = 6
	puff.rings = 3
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	puff.material = material
	smoke.mesh = puff
	var fade := Gradient.new()
	fade.set_color(0, Color(0.15, 0.15, 0.15, 0.8))
	fade.set_color(1, Color(0.3, 0.3, 0.3, 0.0))
	smoke.color_ramp = fade
	add_child(smoke)


func _fall(delta: float) -> void:
	_velocity.y -= 12.0 * delta
	_velocity.x = move_toward(_velocity.x, 0.0, delta * 2.0)
	_velocity.z = move_toward(_velocity.z, 0.0, delta * 2.0)
	var next := global_position + _velocity * delta
	var query := PhysicsRayQueryParameters3D.create(global_position, next + Vector3.DOWN * 1.4, 3)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() or next.y < -10.0:
		var impact: Vector3 = hit.get("position", next)
		Effects.explosion(get_parent(), impact)
		Eventos.explosion.emit(impact)
		queue_free()
		return
	global_position = next
	rotation.y += delta * 3.0
	rotation.z += delta * 0.7


func _roof_height(point: Vector3) -> float:
	var top := Vector3(point.x, maxf(point.y + 80.0, 100.0), point.z)
	var query := PhysicsRayQueryParameters3D.create(top, Vector3(point.x, -100.0, point.z), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return (hit["position"] as Vector3).y if not hit.is_empty() else 0.0


func _build_lights() -> void:
	var positions: Array[Vector3] = [Vector3(-0.88, 0.52, 5.66), Vector3(0.88, 0.52, 5.66), Vector3(0.0, 0.52, 6.8)]
	var colors: Array[Color] = [Color("ff2424"), Color("25ff70"), Color("ffffff")]
	for index in range(positions.size()):
		var lamp := MeshInstance3D.new()
		var bulb := SphereMesh.new()
		bulb.radius = 0.09
		bulb.height = 0.18
		bulb.radial_segments = 8
		bulb.rings = 4
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = colors[index]
		material.emission_enabled = true
		material.emission = colors[index]
		material.emission_energy_multiplier = 3.0
		material.disable_fog = true
		lamp.mesh = bulb
		lamp.material_override = material
		lamp.position = positions[index]
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lamp)
		_navigation.append(lamp)
	_beam = MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.1
	cone.bottom_radius = 3.5
	cone.height = 1.0
	cone.radial_segments = 32
	cone.cap_top = false
	cone.cap_bottom = false
	var beam_material := StandardMaterial3D.new()
	beam_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	beam_material.disable_fog = true
	beam_material.albedo_color = Color(1.0, 0.93, 0.68, 0.045)
	_beam.mesh = cone
	_beam.material_override = beam_material
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)
	_ground_light = MeshInstance3D.new()
	var disk := PlaneMesh.new()
	disk.size = Vector2(7.0, 7.0)
	var ground_material := ShaderMaterial.new()
	ground_material.shader = GROUND_LIGHT
	_ground_light.mesh = disk
	_ground_light.material_override = ground_material
	_ground_light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ground_light)


func _update_searchlight(target_point: Vector3) -> void:
	var query := PhysicsRayQueryParameters3D.create(target_point + Vector3.UP, target_point + Vector3.DOWN * 100.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		_beam.hide()
		_ground_light.hide()
		_spot.look_at(target_point, Vector3.FORWARD)
		return
	var floor_point: Vector3 = hit["position"]
	var normal: Vector3 = hit["normal"]
	_ground_light.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, normal)), floor_point + normal * 0.06)
	_spot.look_at(floor_point, Vector3.FORWARD)
	var beam_axis := _spot.global_position - floor_point
	_beam.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, beam_axis.normalized())).scaled_local(Vector3(1.0, beam_axis.length(), 1.0)), (floor_point + _spot.global_position) * 0.5)
