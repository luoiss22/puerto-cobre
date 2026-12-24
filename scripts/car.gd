class_name DriveableCar
extends CharacterBody3D

static var _brake_overlays := {}
static var _traffic_meshes: Dictionary[PackedScene, Mesh] = {}

const GEAR_LIMITS: Array[float] = [0.34, 0.59, 0.82, 1.16]
const SHIFT_TIME := 0.13
const Controles := preload("res://scripts/controles.gd")
const MeshLod := preload("res://scripts/mesh_lod.gd")
# Piezas pequeñas de la suspensión, los frenos y la cabina de los modelos de Vinish.
const NEAR_MATERIALS := [
	"Bolt", "Spring", "Damper", "Pad", "Caliper_Red", "Caliper_Black", "Caliper_Grey",
	"Disc", "Disc_Hat", "Speaker", "Belt", "Belt_Red", "Pedal", "Screens", "Screen_Edge",
]
# Interior, bajos y detalles que a más de detail_range no se distinguen. Cada material es una llamada de dibujo.
const FAR_MATERIALS := NEAR_MATERIALS + [
	"Seat", "Seat_Cream", "Seat_Tan", "Seat_Insert", "Seat_Insert_Cream", "Seat_Insert_Tan",
	"Carpet", "Headliner", "Headliner_Dark", "Wood", "Under", "Chassis", "Steel", "Cast",
	"Exhaust", "Wiper", "Plate_Back", "Reflector", "Handle_Cup", "Projector", "Lamp_Wall",
	"Satin", "Alu", "Gap", "Mirror",
]

const SIREN_RED := Color(1.0, 0.15, 0.12)
const SIREN_BLUE := Color(0.2, 0.45, 1.0)
const POLICE_TINTS := {
	"policia": Color(1.0, 1.0, 1.0),
	"swat": Color(0.32, 0.34, 0.38),
	"ejercito": Color(0.5, 0.58, 0.36),
}

@export var definition: VehicleDefinition
@export var traffic_route: PackedVector3Array
@export var route_start_index: int = 0

var leaving: bool = false
var _wreck_time: float = 0.0
var _traffic_wait: float = 0.0
var _traffic_elapsed := 0.0
var _traffic_input := Vector2.ZERO
var _traffic_clear := false
var _has_merged_mesh := false
var _traffic_stuck: float = 0.0
var _horn_time: float = 0.0
var _pass_points: PackedVector3Array
var _pass_index: int = 0
var _traffic_reverse: float = 0.0
var _traffic_reverse_cooldown: float = 0.0
var _traffic_pass_retry: float = 0.0
var _crossing_scan_time: float = 0.0
var _near_crossings: Array[Pedestrian] = []
var _siren_scan_time: float = 0.0
var _siren_behind := false
var _pull_over: float = 0.0
var _driver_active: bool = false
var stopping_for_entry := false
var _player_siren := false
var signed_speed: float = 0.0
var health: float = 1000.0
var max_health: float = 1000.0
var is_destroyed: bool = false
## Se perdió en el agua (isla_mundo.gd)
var hundido := false
var police_kind: String = ""
var pursuit_target: Node3D
## Coche que huye de este nodo por la cuadrícula (misión de vigilante)
var flee_from: Node3D:
	set(value):
		flee_from = value
		wake()
var _flee_target := Vector3.ZERO
var _flee_repick := 0.0
## Mientras sea verdadero el conductor no puede mover el coche, por ejemplo en el taller
var input_locked: bool = false
## Sin vida el coche arde unos segundos antes de explotar
var burning: bool = false
var _burn_time := 0.0
var _fire: CPUParticles3D
signal ignited
## Velocidad extra en m/s con la que una patrulla se acerca al coche que persigue
var ram_margin: float = 4.0
var deployed: bool = false
var crew_deployed_once: bool = false
var _spawn: Transform3D
var _route_index: int = 0
var _obstacle_query := PhysicsRayQueryParameters3D.new()
var _sight_query := PhysicsRayQueryParameters3D.new()
var _clearance := PhysicsShapeQueryParameters3D.new()
var _rear_query: PhysicsShapeQueryParameters3D
var _steering := 0.0
var _curvature := 0.0
var _spin := 0.0
var _body_pitch := 0.0
var _impact_pitch := 0.0
var _impact_roll := 0.0
var _brake_hold := 0.0
var _brake_linger := 0.0
var _brake_meshes: Array[MeshInstance3D] = []
var _brake_overlay: ShaderMaterial
var _brakes_lit := false
var _grip_recovery := 0.0

var ground_speed: float:
	get:
		return Vector2(velocity.x, velocity.z).length()
var _waypoint: Vector3
var _path_refresh: float = 0.0
var _stuck_time: float = 0.0
var _reverse_time: float = 0.0
var _reverse_steer: float = 0.0
var _hit_cooldowns: Dictionary = {}
var _siren: Array[MeshInstance3D] = []
var _siren_time: float = 0.0
var _siren_audio: AudioStreamPlayer3D
var _engine_audio: AudioStreamPlayer3D
var _engine_volume_db := 0.0
var _shift_time := 0.0
var gear := 1
var _skid_audio: AudioStreamPlayer3D
var _skid_volume_db := 0.0
var skid_intensity := 0.0
var _smoke: CPUParticles3D
var _damaged_by_player: bool = false
var _body: Node3D
var _hubs: Array[Node3D] = []
var _rest_centers := PackedVector3Array()
var _wheelbase := 2.7
var _track_width := 1.65
var _surface_pitch := 0.0
var _surface_roll := 0.0
var _ramp_normal := Vector3.ZERO
var _last_ramp := false
## Pegarse al asfalto en las crestas pequeñas; las rampas de acrobacias no cambian
const CREST_LOOKAHEAD := 1.6
const CREST_AIR_TIME := 0.35
const CREST_SNAP_HEIGHT := 0.9
const CREST_PULL := 38.0
var _airborne_time := 0.0
var _jump_from_ramp := false
var _jump_start := Vector3.ZERO
var _fall_speed := 0.0
var _stunt_pitch := 0.0
var _drift_time := 0.0
var _drift_score := 0.0
var _drift_grace := 0.0
var _on_raised_surface := false
var _loose_ground := 0.0
var _wheel_ray := PhysicsRayQueryParameters3D.new()
var wheel_meshes: Array[MeshInstance3D] = []

@onready var visual: Node3D = $Visual

var is_player_driven: bool:
	get:
		return _driver_active


## Siempre el mismo número para el mismo coche: sale de dónde apareció
func _suerte(sal: int) -> int:
	var at := (global_position * 10.0).round()
	return absi(hash(Vector3i(int(at.x), sal, int(at.z))))


## El tráfico y los estacionados piden un modelo y aquí sale ese o una de sus variantes
func _elegir_variante() -> void:
	if definition.variantes.is_empty() or police_kind != "":
		return
	var opciones: Array[VehicleDefinition] = []
	for k in definition.peso:
		opciones.append(definition)
	opciones.append_array(definition.variantes)
	# Los largos solo circulan: en un cajón invaden al de junto
	if traffic_route.is_empty():
		opciones = opciones.filter(func(d: VehicleDefinition) -> bool: return d.collision_size.z < 5.7)
	if not opciones.is_empty():
		definition = opciones[_suerte(1) % opciones.size()]


func _ready() -> void:
	_elegir_variante()
	_body = definition.model.instantiate() as Node3D
	_body.name = "Model"
	visual.add_child(_body)
	_prepare_brake_lights()
	var lejos := _body.find_child("Lejos", true, false) as MeshInstance3D
	if lejos != null:
		_prepare_single_distant(lejos)
	elif definition.detail_range > 0.0 and not definition.merge_distant:
		_prepare_distant_meshes()
	_wheel_ray.collision_mask = 1
	for wheel_name in ["WheelFrontLeft", "WheelFrontRight", "WheelBackLeft", "WheelBackRight"]:
		var wheel := _body.find_child(wheel_name, true, false) as MeshInstance3D
		if wheel == null:
			continue
		var hub := wheel.get_parent() as Node3D
		if hub == null or hub == _body:
			continue
		# Las ruedas conservan el contacto cuando se inclina la carrocería
		hub.reparent(visual)
		_hubs.append(hub)
		_rest_centers.append(hub.position)
		wheel_meshes.append(wheel)
	if _hubs.size() == 4:
		_wheelbase = maxf(0.5, (_rest_centers[2].z + _rest_centers[3].z - _rest_centers[0].z - _rest_centers[1].z) * 0.5)
		_track_width = maxf(0.5, _rest_centers[1].x - _rest_centers[0].x)
		if definition.merge_distant and definition.detail_range > 0.0:
			_prepare_traffic_mesh()
	var size := definition.collision_size
	add_child(preload("res://scripts/contact_shadow.gd").new(Vector2(size.x * 1.32, size.z * 1.14)))
	var shape := _chassis(size)
	$CollisionShape3D.shape = shape
	$CollisionShape3D.position.y = size.y * 0.5
	max_health = Ajustes.num("coches", "vida")
	health = max_health
	_clearance.shape = shape
	_clearance.collision_mask = 7
	_clearance.exclude = [get_rid()]
	_sight_query.collision_mask = 1
	# Los coches de las escenas se colocaron cuando la ciudad era plana: se suben al terreno
	var ground := CityGrid.ground_y(global_position.x, global_position.z)
	var slope := CityTerrain.normal_at(global_position.x, global_position.z)
	var deck := maxf(maxf(Isla.deck_y(global_position.x, global_position.z), Volcan.deck_y(global_position.x, global_position.z)), Cardenillo.deck_y(global_position.x, global_position.z))
	if Ensanche.contains(Vector2(global_position.x, global_position.z)):
		deck = maxf(deck, CityGrid.deck_y(global_position.x, global_position.z))
	if deck > ground and global_position.y >= deck - 0.1:
		ground = deck
		var left_y := CityGrid.surface_y(global_position.x - 0.5, global_position.z, deck)
		var right_y := CityGrid.surface_y(global_position.x + 0.5, global_position.z, deck)
		var back_y := CityGrid.surface_y(global_position.x, global_position.z - 0.5, deck)
		var front_y := CityGrid.surface_y(global_position.x, global_position.z + 0.5, deck)
		slope = Vector3(left_y - right_y, 1.0, back_y - front_y).normalized()
	var clearance := (absf(slope.dot(global_basis.x)) * size.x + absf(slope.dot(global_basis.z)) * size.z) * 0.5 / slope.y
	global_position.y = maxf(global_position.y, ground + maxf(0.3, clearance + 0.08))
	for index in traffic_route.size():
		var point := traffic_route[index]
		# Sobre un puente la ruta va en la losa, no en el fondo del agua
		traffic_route[index] = CityGrid.lift(Vector3(point.x, 0.05, point.z))
	_spawn = global_transform
	_route_index = route_start_index
	reset_physics_interpolation()
	_obstacle_query.exclude = [get_rid()]
	_obstacle_query.collision_mask = 7
	add_to_group("driveable_cars")


## Modelos de tools/arma_coches.py: de cerca las piezas, de lejos «Lejos», que además es la que
## hace la sombra de cerca
var _lejos: MeshInstance3D
static var _pinturas_lejos := {}
static var _pinturas_cerca := {}


func _prepare_single_distant(lejos: MeshInstance3D) -> void:
	_lejos = lejos
	for part: MeshInstance3D in _body.find_children("*", "MeshInstance3D", true, false):
		if part == lejos:
			continue
		part.visibility_range_end = definition.detail_range
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for nombre in ["SirenaRoja", "SirenaAzul"]:
		var luz := _body.find_child(nombre, true, false) as MeshInstance3D
		if luz != null:
			luz.visibility_range_end = 0.0
			luz.visible = false
	var sombra := MeshInstance3D.new()
	sombra.name = "Sombra"
	sombra.mesh = lejos.mesh
	sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	sombra.visibility_range_end = definition.detail_range
	# Un poco más chica que el coche: si asoma, le pinta rayas de sombra a la carrocería
	sombra.scale = Vector3(0.95, 0.96, 0.98)
	lejos.get_parent().add_child(sombra)
	lejos.visibility_range_begin = definition.detail_range
	lejos.visibility_range_end = Maqueta.CORTE_CHICOS
	lejos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var color := _pintura_actual()
	if not definition.pinturas.is_empty():
		color = definition.pinturas[_suerte(2) % definition.pinturas.size()]
		_pintar(color)
	lejos.material_override = _pintura_lejos(color)


func _pintura_actual() -> Color:
	var panel := _body.find_child("Body", true, false) as MeshInstance3D
	for surface in panel.mesh.get_surface_count():
		var material := panel.mesh.surface_get_material(surface) as BaseMaterial3D
		if material != null and material.resource_name == "Paint_Base":
			return material.albedo_color
	return Color.GRAY


static func _pintura_lejos(color: Color) -> ShaderMaterial:
	if not _pinturas_lejos.has(color):
		var material := ShaderMaterial.new()
		material.shader = preload("res://shaders/coche_lejos.gdshader")
		material.set_shader_parameter("pintura", color)
		_pinturas_lejos[color] = material
	return _pinturas_lejos[color]


## Los coches del mismo color comparten material
func _pintar(color: Color) -> void:
	for part: MeshInstance3D in _body.find_children("*", "MeshInstance3D", true, false):
		if part == _lejos or part.mesh == null:
			continue
		for surface in part.mesh.get_surface_count():
			var material := part.mesh.surface_get_material(surface) as BaseMaterial3D
			if material == null or material.resource_name != "Paint_Base":
				continue
			var clave := [definition.model, color]
			if not _pinturas_cerca.has(clave):
				var copia := material.duplicate() as BaseMaterial3D
				copia.albedo_color = color
				_pinturas_cerca[clave] = copia
			part.set_surface_override_material(surface, _pinturas_cerca[clave])


func _prepare_traffic_mesh() -> void:
	# Los cuatro modelos civiles comparten una textura entre carrocería y ruedas.
	# Una sola malla por modelo evita dibujar las cinco piezas por separado a distancia.
	var panel := _body.find_child("Body", true, false) as MeshInstance3D
	if panel == null or panel.mesh == null or panel.mesh.get_surface_count() != 1:
		return
	var parts: Array[MeshInstance3D] = [panel]
	parts.append_array(wheel_meshes)
	if not _traffic_meshes.has(definition.model):
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var to_local_space := visual.global_transform.affine_inverse()
		var material := panel.get_active_material(0)
		for part in parts:
			if part.mesh == null or part.mesh.get_surface_count() != 1 or part.get_active_material(0) != material:
				return
			var mesh := MeshLod.simplified(part.mesh, 0.10)
			surface.append_from(mesh, 0, to_local_space * part.global_transform)
		surface.set_material(material)
		var merged := surface.commit()
		if merged == null:
			return
		_traffic_meshes[definition.model] = merged
	var distant := MeshInstance3D.new()
	distant.name = "DistantCar"
	distant.mesh = _traffic_meshes[definition.model]
	distant.visibility_range_begin = definition.detail_range
	distant.visibility_range_end = Maqueta.CORTE_CHICOS
	distant.visibility_range_begin_margin = 2.0
	visual.add_child(distant)
	_has_merged_mesh = true
	# Las cinco piezas cambian juntas aunque sus centros estén a distintas distancias.
	for part in parts:
		part.visibility_parent = part.get_path_to(distant)
	if panel in _brake_meshes:
		_brake_meshes.append(distant)


func _prepare_distant_meshes() -> void:
	var simplified: Dictionary[Mesh, Mesh] = {}
	var shadows: Dictionary[Mesh, Mesh] = {}
	for part: MeshInstance3D in _body.find_children("*", "MeshInstance3D", true, false):
		if not part.mesh or part in _brake_meshes:
			continue
		part.visibility_range_end = definition.detail_range
		# La pieza completa tiene decenas de materiales; su sombra la hace una copia de una sola superficie.
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if part.name == &"Steering":
			continue
		if not shadows.has(part.mesh):
			shadows[part.mesh] = MeshLod.shadow_proxy(part.mesh, 0.05, NEAR_MATERIALS)
		var shadow := MeshInstance3D.new()
		shadow.mesh = shadows[part.mesh]
		shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		shadow.visibility_range_end = definition.detail_range
		part.add_child(shadow)
		if not simplified.has(part.mesh):
			simplified[part.mesh] = MeshLod.simplified(part.mesh, 0.15, FAR_MATERIALS)
		# Al ser hija de la pieza original, la rueda lejana conserva su giro y dirección.
		var distant := MeshInstance3D.new()
		distant.mesh = simplified[part.mesh]
		distant.visibility_range_begin = definition.detail_range
		distant.visibility_range_end = Maqueta.CORTE_CHICOS
		# De lejos basta la mancha de contacto, como en el tráfico.
		distant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.add_child(distant)


func _prepare_brake_lights() -> void:
	for lamp: MeshInstance3D in _body.find_children("Piloto trasero*", "MeshInstance3D", true, false):
		_brake_meshes.append(lamp)
	var separate := not _brake_meshes.is_empty()
	var paint: Texture2D
	if not separate:
		var panel := _body.find_child("Body", true, false) as MeshInstance3D
		if panel == null or panel.mesh == null or panel.mesh.get_surface_count() == 0:
			return
		var material := panel.get_active_material(0) as BaseMaterial3D
		if material == null or material.albedo_texture == null:
			return
		paint = material.albedo_texture
		_brake_meshes.append(panel)
	if not _brake_overlays.has(definition.model):
		var overlay := ShaderMaterial.new()
		overlay.shader = preload("res://shaders/brake_lights.gdshader")
		overlay.set_shader_parameter("separate_lens", separate)
		if not separate:
			overlay.set_shader_parameter("paint", paint)
			overlay.set_shader_parameter("rear_start", definition.collision_size.z * 0.5 - 0.62)
		_brake_overlays[definition.model] = overlay
	_brake_overlay = _brake_overlays[definition.model]


func _set_brake_lights(lit: bool) -> void:
	if _brakes_lit == lit or is_destroyed:
		return
	_brakes_lit = lit
	for panel in _brake_meshes:
		panel.material_overlay = _brake_overlay if lit else null


func _chassis(size: Vector3) -> ConvexPolygonShape3D:
	# El bisel deja libres las esquinas de los parachoques al rozar una pared
	var half := size * 0.5
	var vertices := PackedVector3Array()
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			for y: float in [-half.y, half.y]:
				vertices.append(Vector3(x * half.x, y, z * (half.z - 0.32)))
				vertices.append(Vector3(x * (half.x - 0.22), y, z * half.z))
	var shape := ConvexPolygonShape3D.new()
	shape.points = vertices
	shape.margin = 0.01
	return shape


## Puertas delanteras que se abren al subir y bajar. Se recortan de la carrocería la primera vez.
var _doors: CarDoors


func set_door(side: float, open: bool) -> void:
	if _doors == null:
		if not open or _body == null:
			return
		# Las puertas cuelgan de la carrocería para hundirse e inclinarse con ella
		_doors = CarDoors.new(self, _body)
	_doors.set_open(side, open)


## Marco de la carrocería (incluye hundimiento e inclinación). El asiento y las puertas lo siguen
func seat_frame() -> Transform3D:
	return _body.global_transform if _body != null else global_transform


func seat_frame_interpolated() -> Transform3D:
	return _body.get_global_transform_interpolated() if _body != null else get_global_transform_interpolated()


func _process(delta: float) -> void:
	if _doors != null and _doors.is_moving():
		_doors.update(delta)


## Pasos de física entre cálculos completos. El tráfico lejano piensa cada 3 o 5 pasos y en los
## de en medio solo avanza con la velocidad que ya traía, así se mueve igual de suave.
var _stride := 1
var _lag := 0.0
var _glide := Vector3.ZERO
const LEJOS := 100.0
const LEJOS_SIN_VER := 45.0
const MUY_LEJOS := 220.0


func _physics_process(delta: float) -> void:
	if _stride > 1:
		_lag += delta
		if (Engine.get_physics_frames() + get_instance_id()) % _stride != 0:
			global_position += _glide * delta
			return
		delta = _lag
	_lag = 0.0
	_step(delta)
	_stride = _next_stride()
	if _stride > 1:
		# Solo lo horizontal: la vertical real trae el jalón con que el cuerpo se pega al piso. La
		# altura sigue la pendiente que hay hasta el próximo cálculo completo.
		var pace := get_real_velocity()
		_glide = Vector3(pace.x, 0.0, pace.z).limit_length(Vector2(velocity.x, velocity.z).length())
		var span := get_physics_process_delta_time() * _stride
		var at := global_position
		_glide.y = (CityGrid.surface_y(at.x + _glide.x * span, at.z + _glide.z * span, at.y) - CityGrid.surface_y(at.x, at.z, at.y)) / span


func _next_stride() -> int:
	if (_driver_active or police_kind != "" or burning or is_destroyed or stopping_for_entry or traffic_route.is_empty()
			or is_instance_valid(flee_from) or not _hit_cooldowns.is_empty() or _grip_recovery > 0.0 or not is_on_floor()):
		return 1
	var view := get_viewport().get_camera_3d()
	if view == null:
		return 1
	var gap := global_position.distance_squared_to(view.global_position)
	if gap > MUY_LEJOS * MUY_LEJOS:
		return 5
	if gap > LEJOS * LEJOS:
		return 3
	return 3 if gap > LEJOS_SIN_VER * LEJOS_SIN_VER and not view.is_position_in_frustum(global_position + Vector3.UP) else 1


## Un estacionado quieto deja de gastar física. Lo despiertan un golpe, un daño o quien se suba;
## por si algo más lo empuja, isla_mundo.gd revisa cada medio segundo que siga en cero.
func _sleep() -> void:
	if _hit_cooldowns.is_empty() and not _player_siren and velocity.length_squared() < 0.0001:
		velocity = Vector3.ZERO
		_set_brake_lights(false)
		set_physics_process(false)


func wake() -> void:
	_stride = 1
	if not is_physics_processing() and is_inside_tree():
		set_physics_process(true)


func _step(delta: float) -> void:
	_tick_cooldowns(delta)
	_update_siren(delta)
	if burning:
		_burn_time += delta
		_grow_fire()
		if _burn_time >= Ajustes.num("coches", "segundos_fuego"):
			_explode()
	if is_destroyed:
		_wreck_time += delta
		if not _driver_active and _wreck_time > Ajustes.num("trafico", "segundos_retirar_destruido"):
			var camera := get_viewport().get_camera_3d()
			if camera == null or not camera.is_position_in_frustum(global_position + Vector3.UP):
				queue_free()
				return
		signed_speed = 0.0
		if is_on_floor() and velocity.is_zero_approx():
			return
		velocity.x = move_toward(velocity.x, 0.0, 12.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 12.0 * delta)
		velocity.y = -0.5 if is_on_floor() else velocity.y - 22.0 * delta
		move_and_slide()
		return
	var throttle := 0.0
	var steer := 0.0
	var ai_brake := false
	var far_traffic := false
	_brake_linger = maxf(0.0, _brake_linger - delta)
	if _driver_active and input_locked:
		ai_brake = true
	elif _driver_active:
		throttle = -1.0 if Input.is_action_pressed("reverse") else Input.get_action_strength("accelerate")
		steer = 0.0 if Input.is_action_pressed("camera_look") else -Controles.stick().x
		_horn_time = maxf(0.0, _horn_time - delta)
		if Input.is_action_just_pressed("horn"):
			if not _siren.is_empty():
				_set_player_siren(not _player_siren)
			elif _horn_time <= 0.0:
				_horn_time = 0.35
				Sonidos.play_horn(self)
				Eventos.alboroto.emit(global_position - global_basis.z * 3.0, 4.5)
	elif stopping_for_entry or burning:
		ai_brake = true
	elif is_instance_valid(flee_from):
		var flight := _flee_controls(delta)
		steer = flight.x
		throttle = flight.y
	elif police_kind != "" and is_instance_valid(pursuit_target) and not deployed:
		var pursuit := _pursuit_controls(delta)
		steer = pursuit.x
		throttle = pursuit.y
	elif police_kind != "" and is_instance_valid(pursuit_target) and deployed:
		ai_brake = true
	elif police_kind != "" or not traffic_route.is_empty():
		if police_kind != "" and not leaving:
			leave_patrol()
		var view := get_viewport().get_camera_3d()
		far_traffic = (police_kind == "" and view != null
			and global_position.distance_squared_to(view.global_position) > 100.0 * 100.0)
		_traffic_elapsed += delta
		# Alternar los coches por turno solo en vías despejadas, conservando el
		# tiempo real de los temporizadores y el movimiento en cada paso de física.
		var reuse := far_traffic and _traffic_clear and _grip_recovery <= 0.0 and _traffic_elapsed < 0.05
		if not reuse or (Engine.get_physics_frames() + get_instance_id()) % 3 == 0:
			_traffic_input = _traffic_controls(_traffic_elapsed)
			_traffic_elapsed = 0.0
		steer = _traffic_input.x
		throttle = _traffic_input.y
	elif _is_resting():
		_sleep()
		return
	var handbrake := _driver_active and Input.is_action_pressed("handbrake")
	if handbrake or ai_brake or throttle * signed_speed < -0.01:
		_brake_linger = 0.16
	if throttle * signed_speed > 0.1 and not handbrake:
		_brake_linger = 0.0
	_set_brake_lights(_brake_linger > 0.0)
	var previous_basis := global_basis
	_drive(delta, steer, throttle, handbrake, ai_brake)
	var before := Vector3(velocity.x, 0.0, velocity.z)
	var falling := velocity.y
	move_and_slide()
	_handle_collisions(before)
	signed_speed = Vector3(velocity.x, 0.0, velocity.z).dot(-global_basis.z)
	var simplified := far_traffic and _has_merged_mesh and not CityGrid.near_loose_ground(global_position)
	_track_air(delta, falling, simplified)
	if _driver_active:
		_update_tire_slip(delta, handbrake, throttle)
		_update_engine_sound(delta, throttle, handbrake)
	if simplified:
		_loose_ground = 0.0
		_surface_pitch = 0.0
		_surface_roll = 0.0
		_body.position.y = 0.0
	else:
		_update_wheels(previous_basis, handbrake)
	var lean := clampf(-_steering * absf(signed_speed) * 0.0018 + _impact_roll, -0.105, 0.105)
	_body.rotation.z = lerpf(_body.rotation.z, _surface_roll + lean, 1.0 - exp(-10.0 * delta))
	_body.rotation.x = lerpf(_body.rotation.x, _surface_pitch + _body_pitch + _impact_pitch + _stunt_pitch, 1.0 - exp(-12.0 * delta))
	_impact_pitch *= exp(-9.0 * delta)
	_impact_roll *= exp(-9.0 * delta)
	if global_position.y < -10.0:
		recover()


func _update_wheels(previous_basis: Basis, handbrake: bool) -> void:
	var local_basis := global_basis.transposed()
	var old_axes := local_basis * previous_basis
	var travel := local_basis * get_position_delta()
	_loose_ground = 0.0
	var check_ground := is_on_floor() and CityGrid.near_loose_ground(global_position)
	for i in _hubs.size():
		var hub := _hubs[i]
		var center := _rest_centers[i]
		# Cada rueda aporta su parte del agarre al cruzar el límite del pasto
		if check_ground:
			match CityGrid.ground_at(to_global(center)):
				CityGrid.Ground.GRASS:
					_loose_ground += 0.25
				CityGrid.Ground.DIRT:
					_loose_ground += 0.16
		if hub.name == &"FrontLeft" or hub.name == &"FrontRight":
			# La rueda interior describe un radio más corto que la exterior
			var steer_angle := atan2(_wheelbase * _curvature, 1.0 + center.x * _curvature)
			if not is_equal_approx(hub.rotation.y, steer_angle):
				hub.rotation.y = steer_angle
		elif handbrake:
			continue
		var wheel_travel := travel + center - old_axes * center
		var spin := wheel_travel.dot(hub.basis.z) / definition.wheel_radius
		if not is_zero_approx(spin):
			wheel_meshes[i].rotation.x = wrapf(wheel_meshes[i].rotation.x + spin, -PI, PI)
	_align_to_surface()


func _align_to_surface() -> void:
	if _hubs.size() != 4:
		return
	# La caja del chasis apoya primero la esquina cuesta arriba. Cada rueda
	# sigue el pavimento bajo su eje. Solo se consulta la física cerca de un bordillo.
	var pos := global_position
	var grounded := is_on_floor() and _ramp_normal == Vector3.ZERO
	var dx := absf(pos.x - roundf(pos.x / CityGrid.PITCH) * CityGrid.PITCH)
	var dz := absf(pos.z - roundf(pos.z / CityGrid.PITCH) * CityGrid.PITCH)
	var near_curb := grounded and minf(dx, dz) > CityGrid.ROAD_HALF - 3.0
	var raised := grounded and (near_curb or get_floor_normal().y < 0.99999 or pos.y - CityGrid.surface_y(pos.x, pos.z, pos.y) > 0.055)
	if not raised and not _on_raised_surface:
		return
	_on_raised_surface = raised
	var front := 0.0
	var rear := 0.0
	var lateral := 0.0
	for i in 4:
		var center := _rest_centers[i]
		var height := 0.0
		if raised:
			var base := to_global(Vector3(center.x, 0.0, center.z))
			# Sobre un puente la llanta apoya en la losa y no en el fondo del dren
			var road_y := CityGrid.surface_y(base.x, base.z, pos.y) + CityTerrain.COLLISION_LIFT
			height = road_y - pos.y
			if near_curb:
				_wheel_ray.from = Vector3(base.x, road_y + 0.20, base.z)
				_wheel_ray.to = Vector3(base.x, road_y - 0.08, base.z)
				var hit := get_world_3d().direct_space_state.intersect_ray(_wheel_ray)
				if not hit.is_empty() and hit.normal.y > 0.8:
					height = hit.position.y - pos.y
			height = clampf(height, -1.25, 0.15)
		_hubs[i].position.y = center.y + height
		if i < 2:
			front += height
		else:
			rear += height
		lateral += height if i % 2 == 1 else -height
	_body.position.y = (front + rear) * 0.25
	_surface_pitch = atan2((front - rear) * 0.5, _wheelbase)
	_surface_roll = atan2(lateral * 0.5, _track_width)


func _update_tire_slip(delta: float, handbrake: bool, throttle: float) -> void:
	var motion := get_real_velocity()
	var speed := Vector2(motion.x, motion.z).length()
	var slip := smoothstep(2.2, 8.5, absf(motion.dot(global_basis.x)))
	if handbrake:
		slip = maxf(slip, smoothstep(2.0, 13.0, speed))
	elif throttle * signed_speed < -0.1:
		slip = maxf(slip, 0.55 * smoothstep(12.0, 26.0, speed))
	if not is_on_floor() or speed < 1.5:
		slip = 0.0
	_track_drift(delta, speed, absf(motion.dot(global_basis.x)))
	skid_intensity = move_toward(skid_intensity, slip, delta * (10.0 if slip > skid_intensity else 6.0))
	if _skid_audio == null:
		return
	if skid_intensity < 0.01:
		if _skid_audio.playing:
			_skid_audio.stop()
		return
	_skid_audio.volume_db = _skid_volume_db + linear_to_db(skid_intensity) - _loose_ground * 16.0
	_skid_audio.pitch_scale = 0.88 + skid_intensity * 0.22 + minf(speed * 0.006, 0.18)
	if not _skid_audio.playing:
		_skid_audio.play()


# Derrapes del jugador: cuenta los metros que el coche avanza de lado a buena velocidad
func _track_drift(delta: float, speed: float, sideways: float) -> void:
	var drifting := is_on_floor() and speed > 11.0 and sideways > 2.8 and not is_destroyed
	if drifting:
		_drift_time += delta
		_drift_score += sideways * delta
		_drift_grace = 0.45
		return
	if _drift_time <= 0.0:
		return
	_drift_grace -= delta
	if _drift_grace > 0.0 and is_on_floor():
		return
	if _drift_time >= 0.8:
		Eventos.derrape.emit(minf(_drift_time, 10.0), minf(_drift_score, 60.0))
	_drift_time = 0.0
	_drift_score = 0.0


func _update_gear(delta: float, speed: float) -> void:
	_shift_time = maxf(0.0, _shift_time - delta)
	if speed < 0.5:
		gear = 1
		_shift_time = 0.0
		return
	if _shift_time > 0.0 or not is_on_floor():
		return
	# Umbrales separados para evitar cambios repetidos al mantener una velocidad
	var ratio := speed / definition.top_speed
	if gear < GEAR_LIMITS.size() and ratio >= GEAR_LIMITS[gear - 1]:
		gear += 1
		_shift_time = SHIFT_TIME
	elif gear > 1 and ratio < GEAR_LIMITS[gear - 2] * 0.78:
		gear -= 1
		_shift_time = SHIFT_TIME


func _update_engine_sound(delta: float, throttle: float, handbrake: bool) -> void:
	if _engine_audio == null:
		return
	var redline := definition.top_speed * GEAR_LIMITS[gear - 1] if signed_speed >= 0.0 else 9.0
	var rpm := clampf(absf(signed_speed) / redline, 0.0, 1.0)
	var load := absf(throttle) if not handbrake and throttle * signed_speed >= 0.0 and _brake_hold <= 0.0 else 0.0
	load *= 1.0 - _shift_time / SHIFT_TIME
	var tone := clampf(1.0 + (1350.0 - definition.mass_kg) * 0.00018, 0.85, 1.08)
	var target := (0.72 + rpm * 1.23 + load * 0.19) * tone
	_engine_audio.pitch_scale = lerpf(_engine_audio.pitch_scale, target, 1.0 - exp(-14.0 * delta))
	var volume := _engine_volume_db - 7.0 + 4.0 * load + 3.0 * rpm
	_engine_audio.volume_db = lerpf(_engine_audio.volume_db, volume, 1.0 - exp(-10.0 * delta))


func _drive(delta: float, steer: float, throttle: float, handbrake: bool, brake: bool) -> void:
	var forward := -global_basis.z
	var planar := Vector3(velocity.x, 0.0, velocity.z)
	var speed := planar.dot(forward)
	var previous := speed
	if _driver_active:
		_update_gear(delta, speed)
	_grip_recovery = maxf(0.0, _grip_recovery - delta)
	_brake_hold = maxf(0.0, _brake_hold - delta)
	var parked := not _driver_active and traffic_route.is_empty() and police_kind == "" and not is_instance_valid(flee_from)
	var traction := 1.0 - _loose_ground * 0.42
	if is_on_floor():
		if handbrake or brake or parked:
			var deceleration := 12.0 if parked else 24.0
			if handbrake:
				deceleration = lerpf(18.0, 10.0, absf(steer))
				if absf(speed) > 3.0:
					_grip_recovery = maxf(_grip_recovery, 0.22)
			speed = move_toward(speed, 0.0, deceleration * traction * delta)
		elif throttle * speed < -0.01:
			speed = move_toward(speed, 0.0, 30.0 * traction * delta)
			if _driver_active and is_zero_approx(speed):
				_brake_hold = 0.14
		elif is_zero_approx(throttle):
			speed = move_toward(speed, 0.0, (2.2 + 0.003 * speed * speed + 2.8 * _loose_ground) * delta)
			_brake_hold = 0.0
		elif _brake_hold <= 0.0:
			var limit := definition.top_speed if throttle > 0.0 else 9.0
			limit *= 1.0 - _loose_ground * 0.36
			var force := definition.acceleration * traction * (1.0 - 0.42 * clampf(absf(speed) / limit, 0.0, 1.0))
			if _driver_active and throttle > 0.0:
				force *= 1.0 - 0.65 * _shift_time / SHIFT_TIME
			var rate := force * absf(throttle) if absf(speed) < limit else 4.0 + 2.8 * _loose_ground
			speed = move_toward(speed, signf(throttle) * limit, rate * delta)
	var steer_response := 8.5 if is_zero_approx(steer) else 5.8
	if _driver_active:
		if _steering * steer < 0.0 or absf(steer) < absf(_steering):
			steer_response = 11.0
		else:
			steer_response = lerpf(8.0, 4.2, smoothstep(6.0, 27.0, absf(speed)))
	_steering = move_toward(_steering, steer, delta * steer_response)
	var turn := clampf(speed / 5.5, -1.0, 1.0)
	var steering_rate := lerpf(1.8, 0.92, clampf(absf(speed) / definition.top_speed, 0.0, 1.0))
	_curvature = _steering * steering_rate / maxf(absf(speed), 5.5)
	if handbrake:
		steering_rate *= lerpf(1.25, 1.45, smoothstep(6.0, 11.0, absf(speed)))
	var yaw := _steering * turn * steering_rate if is_on_floor() else 0.0
	var clearance_push := _turn_if_clear((yaw + _spin) * delta, speed)
	_spin = move_toward(_spin, 0.0, 3.6 * delta)
	# Proyectar después de girar conserva la energía al soltar el acelerador
	planar += forward * (speed - previous)
	var sliding := 1.0 if handbrake else smoothstep(0.0, 0.16, _grip_recovery)
	var grip := lerpf(12.0, 2.6, sliding) * traction
	if is_on_floor():
		planar -= global_basis.x * planar.dot(global_basis.x) * (1.0 - exp(-grip * delta))
	velocity.x = planar.x + clearance_push.x
	velocity.z = planar.z + clearance_push.z
	if is_on_floor() and _ramp_normal != Vector3.ZERO:
		# Sobre una rampa la velocidad sigue la pendiente, así al salir conserva el impulso hacia arriba
		velocity.y = -(_ramp_normal.x * velocity.x + _ramp_normal.z * velocity.z) / _ramp_normal.y - 0.3
	elif is_on_floor():
		# En las lomas de la ciudad la velocidad sigue el piso, así no despega en cada cresta
		var floor_normal := get_floor_normal()
		velocity.y = -(floor_normal.x * velocity.x + floor_normal.z * velocity.z) / maxf(floor_normal.y, 0.5) - 0.5
		# Mirar un poco adelante: si la calle empieza a bajar, la velocidad ya baja con
		# ella y el coche no sale disparado de una cresta suave
		var flat_speed := Vector2(velocity.x, velocity.z).length()
		if flat_speed > 3.0:
			var pos := global_position
			var ahead := pos + Vector3(velocity.x, 0.0, velocity.z) * (CREST_LOOKAHEAD / flat_speed)
			var here_y := CityGrid.surface_y(pos.x, pos.z, pos.y)
			var ahead_y := CityGrid.surface_y(ahead.x, ahead.z, pos.y)
			var follow := (ahead_y - here_y) * flat_speed / CREST_LOOKAHEAD
			velocity.y = minf(velocity.y, follow - 0.5)
	else:
		velocity.y = maxf(-45.0, velocity.y - 22.0 * delta)
		# Un brinco corto fuera de las rampas (un bache, un cambio de pendiente)
		# vuelve pronto al asfalto en lugar de flotar
		if not _jump_from_ramp and _airborne_time < CREST_AIR_TIME:
			var pos := global_position
			if pos.y - CityGrid.surface_y(pos.x, pos.z, pos.y) < CREST_SNAP_HEIGHT:
				velocity.y -= CREST_PULL * delta
	_body_pitch = clampf((speed - previous) / delta * 0.0014, -0.055, 0.03)


# Rampas, tiempo en el aire y aterrizajes
func _track_air(delta: float, falling: float, simplified: bool) -> void:
	var ramp := Vector3.ZERO
	if is_on_floor():
		for index in get_slide_collision_count():
			var collision := get_slide_collision(index)
			var normal := collision.get_normal()
			if normal.y > 0.55 and normal.y < 0.995:
				var other := collision.get_collider()
				if other is Node and (other as Node).is_in_group("stunt_ramps"):
					ramp = normal
					break
	_ramp_normal = ramp
	var forward := -global_basis.z
	var target_pitch := 0.0
	if is_on_floor():
		if _airborne_time > 0.35:
			_land(_fall_speed)
		_airborne_time = 0.0
		_jump_from_ramp = false
		_last_ramp = ramp != Vector3.ZERO
		# La suspensión ya da la inclinación de la calle a los coches cercanos.
		if _last_ramp or _hubs.size() != 4 or simplified:
			var surface := ramp if _last_ramp else get_floor_normal()
			target_pitch = atan2(-surface.dot(forward), surface.y)
	else:
		if _airborne_time == 0.0:
			_jump_from_ramp = _last_ramp
			_jump_start = global_position
		_airborne_time += delta
		_fall_speed = falling
		if _jump_from_ramp or _airborne_time > 0.25:
			var planar := Vector2(velocity.x, velocity.z).length()
			target_pitch = clampf(atan2(velocity.y, maxf(planar, 4.0)) * 0.75, -0.38, 0.32)
	_stunt_pitch = lerpf(_stunt_pitch, target_pitch, 1.0 - exp(-7.0 * delta))


func _land(fall_speed: float) -> void:
	var impact := absf(minf(fall_speed, 0.0))
	_impact_pitch = clampf(-impact * 0.012, -0.12, 0.0)
	if _driver_active:
		if impact > 4.0:
			Eventos.impacto.emit(clampf(impact / 26.0, 0.0, 0.7))
			Sonidos.play_crash(self, impact * 0.35)
		if _jump_from_ramp:
			var flat := _jump_start - global_position
			flat.y = 0.0
			Eventos.salto.emit(flat.length(), _airborne_time)


func _turn_if_clear(angle: float, speed: float) -> Vector3:
	if absf(angle) < 0.00001:
		return Vector3.ZERO
	var proposed := global_basis.rotated(Vector3.UP, angle)
	_clearance.transform = Transform3D(proposed, global_position + Vector3.UP * (definition.collision_size.y * 0.5 + 0.11))
	var space := get_world_3d().direct_space_state
	if not space.intersect_shape(_clearance, 1).is_empty():
		_spin = 0.0
		# Al salir de una pared, despejar primero la esquina trasera con el movimiento normal
		if _driver_active and absf(speed) > 0.08:
			var hit := space.get_rest_info(_clearance)
			if not hit.is_empty():
				var normal: Vector3 = hit.normal
				normal.y = 0.0
				normal = normal.normalized()
				if (global_basis.z - proposed.z).dot(normal) * signf(speed) > 0.0:
					var away := minf(0.36, absf(speed) * 0.18)
					return normal * clampf(away - velocity.dot(normal), 0.0, away)
		return Vector3.ZERO
	global_basis = proposed.orthonormalized()
	return Vector3.ZERO


func rear_clearance() -> float:
	const REACH := 4.0
	var size := definition.collision_size
	if _rear_query == null:
		var bumper := BoxShape3D.new()
		bumper.size = Vector3(size.x - 0.08, size.y - 0.22, 0.12)
		_rear_query = PhysicsShapeQueryParameters3D.new()
		_rear_query.shape = bumper
		_rear_query.collision_mask = 7
		_rear_query.exclude = [get_rid()]
	# El borde inferior queda por encima de la rampa de la banqueta
	var origin := to_global(Vector3(0.0, size.y * 0.5 + 0.07, size.z * 0.5 - 0.06))
	_rear_query.transform = Transform3D(global_basis, origin)
	_rear_query.motion = Vector3.ZERO
	var space := get_world_3d().direct_space_state
	if not space.intersect_shape(_rear_query, 1).is_empty():
		return 0.0
	var end := origin + global_basis.z * REACH
	end.y += CityGrid.surface_y(end.x, end.z, origin.y) - CityGrid.surface_y(origin.x, origin.z, origin.y)
	_rear_query.motion = end - origin
	var fraction := space.cast_motion(_rear_query)[0]
	return REACH * fraction if fraction < 1.0 else INF


func _is_resting() -> bool:
	return is_on_floor() and ground_speed < 0.05 and is_zero_approx(_spin) \
		and absf(_body.rotation.x - _surface_pitch - _stunt_pitch) < 0.002 and absf(_body.rotation.z - _surface_roll) < 0.002


func _traffic_controls(delta: float) -> Vector2:
	_traffic_clear = false
	_horn_time = maxf(0.0, _horn_time - delta)
	_traffic_reverse_cooldown = maxf(0.0, _traffic_reverse_cooldown - delta)
	_traffic_pass_retry = maxf(0.0, _traffic_pass_retry - delta)
	var forward := -global_basis.z
	var crossing_gap := _crossing_gap(forward, delta)
	var yielding := crossing_gap < INF
	if _traffic_reverse > 0.0:
		if yielding:
			_traffic_reverse = 0.0
			return Vector2(0.0, 1.0 if signed_speed < -0.2 else 0.0)
		_traffic_reverse -= delta
		var rear := global_position - forward * (definition.collision_size.z * 0.5 - 0.1)
		if not _lane_obstacle(rear, -forward, 4.0).is_empty():
			_traffic_reverse = 0.0
		var reverse_offset := traffic_route[_route_index] - global_position
		reverse_offset.y = 0.0
		var reverse_heading := forward.signed_angle_to(reverse_offset.normalized(), Vector3.UP)
		return Vector2(clampf(-reverse_heading * 1.5, -0.6, 0.6), -0.7 if _traffic_reverse > 0.0 else (1.0 if signed_speed < -0.2 else 0.0))
	var offset := traffic_route[_route_index] - global_position
	offset.y = 0.0
	if offset.length() < 5.0 and _pass_points.is_empty():
		_route_index = (_route_index + 1) % traffic_route.size()
		offset = traffic_route[_route_index] - global_position
		offset.y = 0.0
	if not _pass_points.is_empty():
		offset = _pass_points[_pass_index] - global_position
		offset.y = 0.0
		if offset.length() < 1.7:
			_pass_index += 1
			if _pass_index >= _pass_points.size():
				_pass_points.clear()
				offset = traffic_route[_route_index] - global_position
			else:
				offset = _pass_points[_pass_index] - global_position
			offset.y = 0.0
	var passing := not _pass_points.is_empty()
	_update_pull_over(forward, delta, passing)
	if _pull_over > 0.01:
		offset = _pull_over_aim(offset)
	var heading := forward.signed_angle_to(offset.normalized(), Vector3.UP)
	var target_speed := 4.0 if passing else (7.0 if absf(heading) > 0.55 else 13.0)
	if not passing and traffic_route.size() > 1:
		var next_segment := traffic_route[(_route_index + 1) % traffic_route.size()] - traffic_route[_route_index]
		next_segment.y = 0.0
		if offset.length_squared() > 0.01 and next_segment.length_squared() > 0.01:
			var turn_angle := absf(offset.normalized().signed_angle_to(next_segment.normalized(), Vector3.UP))
			if turn_angle > 0.35:
				var corner_speed := lerpf(7.0, 4.0, clampf(turn_angle / 1.57, 0.0, 1.0))
				target_speed = minf(target_speed, sqrt(corner_speed * corner_speed + 8.0 * maxf(0.0, offset.length() - 5.0)))
	if yielding:
		target_speed = minf(target_speed, sqrt(5.0 * maxf(0.0, crossing_gap - 2.5)))
	if _pull_over > 0.01:
		target_speed = minf(target_speed, lerpf(target_speed, 1.2, _pull_over))
	var front := global_position + forward * (definition.collision_size.z * 0.5 - 0.1)
	var look_ahead := 3.0 + maxf(signed_speed, 0.0) * 0.45 + signed_speed * signed_speed / 32.0
	var hit := _lane_obstacle(front, forward, look_ahead)
	_traffic_clear = (hit.is_empty() and not yielding and not passing
		and absf(heading) < 0.2 and offset.length_squared() > 12.0 * 12.0)
	var blocked_by_traffic := false
	if not hit.is_empty():
		var obstacle := hit["collider"] as Node3D
		var lead_car := obstacle as DriveableCar
		var gap := maxf(0.0, forward.dot(hit.position - front))
		var lead_speed := maxf(0.0, lead_car.velocity.dot(forward)) if lead_car != null else 0.0
		var clearance := maxf(0.0, gap - (0.85 if passing else 2.6))
		target_speed = minf(target_speed, sqrt(lead_speed * lead_speed + 12.0 * clearance))
		if gap < 1.2:
			target_speed = 0.0
		var stationary := not obstacle is CharacterBody3D or (obstacle as CharacterBody3D).velocity.length() < 1.8
		if stationary:
			_traffic_wait += delta
		else:
			_traffic_wait = 0.0
		var person: bool = obstacle is CharacterBody3D and (obstacle as CharacterBody3D).collision_layer & 4 != 0
		if person and not yielding and not obstacle.is_in_group("crossing_pedestrians") and _horn_time <= 0.0:
			Sonidos.play_horn(self)
			_horn_time = 3.0
		var wait := Ajustes.num("trafico", "segundos_antes_rodear") + (1.0 if person else 0.0)
		var queued_car := lead_car != null and not lead_car.traffic_route.is_empty()
		# Ante un encuentro de frente, solo uno de los dos maniobra para ceder el paso
		if queued_car and forward.dot(-lead_car.global_basis.z) < -0.65:
			queued_car = get_instance_id() < lead_car.get_instance_id()
		blocked_by_traffic = person or queued_car or not stationary
		if not yielding and not passing and not queued_car and _traffic_wait >= wait and _traffic_pass_retry <= 0.0:
			_traffic_pass_retry = 0.75
			_try_pass(obstacle)
	else:
		_traffic_wait = 0.0
	if absf(signed_speed) < 0.8 and not blocked_by_traffic and not yielding and not _siren_behind:
		_traffic_stuck += delta
	else:
		_traffic_stuck = 0.0
	if _traffic_stuck >= Ajustes.num("trafico", "segundos_antes_reversa") and _traffic_reverse_cooldown <= 0.0:
		_traffic_clear = false
		_traffic_stuck = 0.0
		var rear := global_position - forward * (definition.collision_size.z * 0.5 - 0.1)
		if _lane_obstacle(rear, -forward, 4.0).is_empty():
			_traffic_wait = 0.0
			_pass_points.clear()
			_traffic_reverse = 0.75
		_traffic_reverse_cooldown = 4.0
	if target_speed < 0.15 and absf(signed_speed) < 0.8:
		_brake_linger = 0.16
	var throttle := clampf((target_speed - signed_speed) * 0.65, 0.0, 1.0)
	if signed_speed > target_speed + 0.5:
		throttle = -1.0
	return Vector2(clampf(heading * 2.0, -1.0, 1.0), throttle)


# Abrir paso: el tráfico se orilla y baja la velocidad cuando una sirena viene detrás
func _update_pull_over(forward: Vector3, delta: float, passing: bool) -> void:
	_siren_scan_time -= delta
	if _siren_scan_time <= 0.0:
		_siren_scan_time = 0.3 + float(get_instance_id() % 5) * 0.02
		_siren_behind = false
		if bool(Ajustes.valor("trafico", "ceder_a_sirenas")) and not passing and police_kind == "":
			for node in get_tree().get_nodes_in_group("police_cars") + get_tree().get_nodes_in_group("player_sirens"):
				var car := node as DriveableCar
				if car == null or car == self or not car.has_siren_on():
					continue
				var relative := car.global_position - global_position
				var behind := -relative.dot(forward)
				if behind < 3.0 or behind > 38.0 or absf(relative.dot(global_basis.x)) > 6.5 or absf(relative.y) > 3.0:
					continue
				if car.velocity.dot(forward) < 4.0:
					continue
				_siren_behind = true
				break
	var goal := 1.0 if _siren_behind else 0.0
	_pull_over = move_toward(_pull_over, goal, delta * (1.4 if _siren_behind else 0.5))


func _pull_over_aim(offset: Vector3) -> Vector3:
	var target := traffic_route[_route_index]
	var previous := traffic_route[(_route_index - 1 + traffic_route.size()) % traffic_route.size()]
	var direction := target - previous
	direction.y = 0.0
	var segment := direction.length()
	if segment < 1.0 or offset.length() < 9.0:
		return offset
	direction /= segment
	var along := (global_position - previous).dot(direction)
	var aim := previous + direction * minf(along + 9.0, segment - 4.0) + direction.cross(Vector3.UP) * 2.2 * _pull_over
	var result := aim - global_position
	result.y = 0.0
	return result if result.length() > 1.0 else offset


func has_police_lights() -> bool:
	return not _siren.is_empty()


func has_siren_on() -> bool:
	if is_destroyed or leaving or _siren.is_empty():
		return false
	if _player_siren:
		return true
	return police_kind != "" and is_instance_valid(pursuit_target) and not deployed


func _crossing_gap(forward: Vector3, delta: float) -> float:
	_crossing_scan_time -= delta
	if _crossing_scan_time <= 0.0:
		_crossing_scan_time = 0.35 + float(get_instance_id() % 7) * 0.015
		_near_crossings.clear()
		for node in get_tree().get_nodes_in_group("crossing_pedestrians"):
			var pedestrian := node as Pedestrian
			if pedestrian != null and global_position.distance_squared_to(pedestrian.global_position) < 900.0:
				_near_crossings.append(pedestrian)
	var nearest := INF
	var side := global_basis.x
	var half_width := definition.collision_size.x * 0.5 + 0.8
	for pedestrian in _near_crossings:
		if not is_instance_valid(pedestrian) or not pedestrian.is_in_group("crossing_pedestrians"):
			continue
		var relative := pedestrian.global_position - global_position
		var at := pedestrian.global_position
		var slope_rise := CityGrid.surface_y(at.x, at.z, global_position.y) - CityGrid.surface_y(global_position.x, global_position.z, global_position.y)
		if absf(relative.y - slope_rise) > 2.0:
			continue
		var crossing := pedestrian.crossing_direction
		if absf(crossing.dot(forward)) > 0.7:
			continue
		var lateral := relative.dot(side)
		var lateral_motion := crossing.dot(side)
		var advance := 0.0
		if absf(lateral) > half_width:
			if lateral * lateral_motion >= 0.0 or absf(lateral_motion) < 0.3:
				continue
			advance = (absf(lateral) - half_width) / absf(lateral_motion)
			if advance > 9.0:
				continue
		var along := (relative + crossing * advance).dot(forward)
		if along < -definition.collision_size.z * 0.5 - 0.5:
			continue
		var gap := along - definition.collision_size.z * 0.5
		if advance > 0.0 and signed_speed > 1.0:
			# Despejar el paso si la parte trasera ya habrá salido antes de que llegue
			var walk_speed := maxf(1.85, pedestrian.velocity.dot(crossing))
			var clear_time := (gap + definition.collision_size.z + 0.75) / signed_speed
			if clear_time + 0.6 < advance / walk_speed:
				continue
		if gap <= 20.0:
			nearest = minf(nearest, maxf(0.0, gap))
	return nearest


func _lane_obstacle(origin: Vector3, direction: Vector3, distance: float) -> Dictionary:
	var nearest := {}
	var reach := distance
	for side: float in [0.0, -1.0, 1.0]:
		var start := origin + global_basis.x * side * definition.collision_size.x * 0.43
		var hit := _traffic_ray(start, start + direction * reach)
		if not hit.is_empty():
			nearest = hit
			reach = maxf(0.01, direction.dot((hit["position"] as Vector3) - start))
	return nearest


func _traffic_ray(from: Vector3, to: Vector3) -> Dictionary:
	# Un rayo horizontal confunde la subida con un obstáculo y pasa encima del tráfico al bajar.
	_obstacle_query.from = Vector3(from.x, CityGrid.surface_y(from.x, from.z, from.y) + 0.75, from.z)
	_obstacle_query.to = Vector3(to.x, CityGrid.surface_y(to.x, to.z, from.y) + 0.75, to.z)
	return get_world_3d().direct_space_state.intersect_ray(_obstacle_query)


func _try_pass(obstacle: Node3D) -> void:
	if not is_instance_valid(obstacle):
		return
	var previous := traffic_route[(_route_index - 1 + traffic_route.size()) % traffic_route.size()]
	var direction := traffic_route[_route_index] - previous
	direction.y = 0.0
	direction = direction.normalized()
	if absf(direction.x) > 0.1 and absf(direction.z) > 0.1:
		return
	if (-global_basis.z).dot(direction) < 0.85:
		return
	var left := Vector3.UP.cross(direction)
	var origin := global_position
	var extent := 3.0
	if obstacle is DriveableCar:
		extent = (obstacle as DriveableCar).definition.collision_size.length() * 0.5
	var along := (obstacle.global_position - origin).dot(direction) + extent + definition.collision_size.z * 0.5 + 2.0
	var entry := origin + left * 5.4 + direction * 2.0
	var exit := origin + left * 5.4 + direction * along
	var return_point := origin + direction * (along + 5.0)
	# Tres rayos cubren la anchura y miran también hacia el tráfico que viene de frente
	for width: float in [-1.1, 0.0, 1.1]:
		var lane := origin + left * (5.4 + width)
		if not _traffic_ray(lane - direction * 5.0, lane + direction * (along + 22.0)).is_empty():
			return
		if not _traffic_ray(origin + direction * width, entry + direction * width).is_empty():
			return
		if not _traffic_ray(exit + direction * width, return_point + direction * width).is_empty():
			return
	_pass_points = PackedVector3Array([entry, exit, return_point])
	_pass_index = 0
	_traffic_wait = 0.0


func leave_patrol() -> void:
	leaving = true
	deployed = false
	pursuit_target = null
	if _siren_audio != null:
		_siren_audio.stop()
	for light in _siren:
		light.visible = false
	var center := Vector2.ZERO
	var nearest := INF
	for candidate in CityGrid.block_centers():
		var distance := candidate.distance_squared_to(Vector2(global_position.x, global_position.z))
		if distance < nearest:
			nearest = distance
			center = candidate
	traffic_route = CityGrid.loop_route(center)
	# La isla amurallada queda lejos de la cuadrícula: ahí se va por la avenida que tenga más cerca
	var aqui := Vector2(global_position.x, global_position.z)
	if GranPlata.contains(aqui):
		nearest = INF
		var vuelta := PackedVector2Array()
		for item: Array in GranPlata.recorridos:
			for q: Vector2 in item[0]:
				if q.distance_squared_to(aqui) < nearest:
					nearest = q.distance_squared_to(aqui)
					vuelta = item[0]
		traffic_route.clear()
		for q in vuelta:
			traffic_route.append(CityGrid.lift(Vector3(q.x, 0.05, q.y)))
	var best := INF
	for index in range(traffic_route.size()):
		var previous := traffic_route[(index - 1 + traffic_route.size()) % traffic_route.size()]
		var closest := Geometry3D.get_closest_point_to_segment(global_position, previous, traffic_route[index])
		var distance := closest.distance_squared_to(global_position)
		if distance < best:
			best = distance
			_route_index = index
	_pass_points.clear()
	_traffic_wait = 0.0
	_traffic_stuck = 0.0


## Huye por las calles hacia un cruce lejano al perseguidor y cambia de meta si se le acerca
func _flee_controls(delta: float) -> Vector2:
	var chaser := flee_from.global_position
	var forward := -global_basis.z
	_flee_repick -= delta
	var target_flat := _flee_target - global_position
	target_flat.y = 0.0
	var chaser_to_target := _flee_target - chaser
	chaser_to_target.y = 0.0
	if _flee_repick <= 0.0 or target_flat.length() < 18.0 or chaser_to_target.length() < target_flat.length() * 0.8:
		_flee_repick = 6.0
		_flee_target = _pick_flee_target(chaser)
	_path_refresh -= delta
	if _path_refresh <= 0.0:
		_path_refresh = 0.25
		_waypoint = CityGrid.pursuit_waypoint(global_position, _flee_target)
	if _reverse_time > 0.0:
		_reverse_time -= delta
		return Vector2(_reverse_steer, -1.0)
	var offset := _waypoint - global_position
	offset.y = 0.0
	if offset.length() < 0.5:
		offset = forward
	var heading := forward.signed_angle_to(offset.normalized(), Vector3.UP)
	var top := definition.top_speed
	if flee_from is DriveableCar:
		# Nunca más rápido que lo que da la patrulla que lo persigue
		top = minf(top, (flee_from as DriveableCar).definition.top_speed)
	var target_speed := top * Ajustes.num("vigilante", "velocidad_huida")
	if absf(heading) > 0.4:
		target_speed = minf(target_speed, 12.0)
	if absf(heading) > 1.1:
		target_speed = minf(target_speed, 6.5)
	if absf(signed_speed) < 1.0:
		_stuck_time += delta
	else:
		_stuck_time = maxf(0.0, _stuck_time - delta)
	if _stuck_time > 1.1:
		_stuck_time = 0.0
		_reverse_time = 1.0
		_reverse_steer = -signf(heading) if absf(heading) > 0.05 else 1.0
	var throttle := 0.0
	if signed_speed < target_speed - 0.5:
		throttle = 1.0
	elif signed_speed > target_speed + 2.0:
		throttle = -1.0
	return Vector2(clampf(heading * 2.0, -1.0, 1.0), throttle)


func _pick_flee_target(chaser: Vector3) -> Vector3:
	var roads := CityGrid.roads()
	var best := global_position
	var best_score := -INF
	for attempt in range(10):
		var point := Vector3(roads[randi() % roads.size()], global_position.y, roads[randi() % roads.size()])
		if StreetPlan.zone(Vector2(point.x, point.z)) != StreetPlan.GRID:
			continue
		var own := Vector2(point.x - global_position.x, point.z - global_position.z).length()
		var theirs := Vector2(point.x - chaser.x, point.z - chaser.z).length()
		if own < 60.0:
			continue
		# Prefiere cruces lejos del perseguidor sin que le quede de paso
		var score := theirs - own * 0.6
		if score > best_score:
			best_score = score
			best = point
	return best


func _pursuit_controls(delta: float) -> Vector2:
	var target_position := pursuit_target.global_position
	var target_velocity := Vector3.ZERO
	if pursuit_target is CharacterBody3D:
		target_velocity = (pursuit_target as CharacterBody3D).velocity
	target_velocity.y = 0.0
	var forward := -global_basis.z
	var flat := target_position - global_position
	flat.y = 0.0
	var distance := flat.length()
	_path_refresh -= delta
	if _path_refresh <= 0.0:
		_path_refresh = 0.25
		_sight_query.from = global_position + Vector3.UP
		_sight_query.to = target_position + Vector3.UP
		var blocked := not get_world_3d().direct_space_state.intersect_ray(_sight_query).is_empty()
		if not blocked and distance < 90.0:
			_waypoint = target_position + target_velocity * clampf(distance / 30.0, 0.0, 1.0)
		else:
			_waypoint = CityGrid.pursuit_waypoint(global_position, target_position)
	if _reverse_time > 0.0:
		_reverse_time -= delta
		return Vector2(_reverse_steer, -1.0)
	var offset := _waypoint - global_position
	offset.y = 0.0
	if offset.length() < 0.5:
		offset = forward
	var heading := forward.signed_angle_to(offset.normalized(), Vector3.UP)
	var target_speed := definition.top_speed * Ajustes.num("policia", "velocidad_patrulla")
	if absf(heading) > 0.45:
		target_speed = minf(target_speed, 13.0)
	if absf(heading) > 1.1:
		target_speed = minf(target_speed, 7.0)
	if pursuit_target is PlayerController and distance < 14.0:
		target_speed = minf(target_speed, distance * 0.7)
	elif not (pursuit_target is DriveableCar) and not (pursuit_target is PlayerController) and distance < 30.0:
		# Buscando donde te vieron por última vez: recorren la zona despacio
		target_speed = minf(target_speed, 7.0)
	elif pursuit_target is DriveableCar and distance < 20.0:
		# Cerca del coche del jugador la patrulla iguala su velocidad y solo lo empuja.
		# Con más estrellas embiste más fuerte
		var target_speed_now := maxf(0.0, (pursuit_target as DriveableCar).velocity.dot(forward))
		target_speed = minf(target_speed, target_speed_now + ram_margin + distance * 0.35)
	if target_speed > 3.0 and absf(signed_speed) < 1.0:
		_stuck_time += delta
	else:
		_stuck_time = maxf(0.0, _stuck_time - delta)
	if _stuck_time > 1.3:
		_stuck_time = 0.0
		_reverse_time = 1.2
		_reverse_steer = -signf(heading) if absf(heading) > 0.05 else 1.0
	var throttle := 0.0
	if signed_speed < target_speed - 0.5:
		throttle = 1.0
	elif signed_speed > target_speed + 2.0:
		throttle = -1.0
	return Vector2(clampf(heading * 2.0, -1.0, 1.0), throttle)


func _handle_collisions(before: Vector3) -> void:
	var incoming := before
	for index in get_slide_collision_count():
		var collision := get_slide_collision(index)
		var normal := collision.get_normal()
		if absf(normal.y) > 0.55:
			continue
		normal.y = 0.0
		normal = normal.normalized()
		var other := collision.get_collider()
		if other == null:
			continue
		var key := other.get_instance_id()
		var car := other as DriveableCar
		var approach := incoming.dot(normal)
		var closing := -approach
		if closing > 2.2 and other is Node and other.is_in_group("breakable_props"):
			other.call("knock", incoming.normalized(), closing)
			velocity += normal * (approach * 0.9 - velocity.dot(normal))
			if _driver_active:
				_impact_feedback(collision.get_position(), normal, closing * 0.08)
				Sonidos.play_crash(self, closing * 0.45)
			continue
		if _driver_active and closing > 7.0 and other is Node and other.is_in_group("breakable_lamps"):
			other.call("fall", incoming.normalized())
			velocity += normal * (approach * 0.78 - velocity.dot(normal))
			_impact_feedback(collision.get_position(), normal, closing * 0.22)
			Sonidos.play_crash(self, closing)
			continue
		var other_push := 0.0
		if car != null:
			other_push = car.velocity.dot(normal)
			closing += other_push
		if closing <= 0.0:
			# El coche de delante ya se aleja. El contacto no debe frenar al que lo sigue
			if car != null and approach < 0.0:
				velocity += normal * (approach - velocity.dot(normal))
			continue
		if other is PlayerController or other is Pedestrian or other is PoliceOfficer:
			if not _hit_cooldowns.has(key):
				var person := other as CharacterBody3D
				var impact_speed := minf(closing, closing + person.velocity.dot(normal))
				_contact_person(person, incoming, impact_speed, normal)
			continue
		# En contacto continuo se comparte velocidad sin repetir el rebote ni el daño
		var new_impact := closing >= 1.0 and not _hit_cooldowns.has(key)
		if car == null and not new_impact:
			incoming = incoming.slide(normal)
			if velocity.dot(normal) < 0.0:
				velocity = velocity.slide(normal)
			continue
		var at := collision.get_position()
		var change := closing * (1.12 if new_impact else 1.0)
		var own_share := 1.0
		if car != null:
			own_share = car.definition.mass_kg / (definition.mass_kg + car.definition.mass_kg)
			var transferred := change * (1.0 - own_share)
			change *= own_share
			car.velocity -= normal * transferred
			car.wake()
			car.signed_speed = car.velocity.dot(-car.global_basis.z)
			if new_impact:
				car._impact_feedback(at, -normal, transferred)
		# move_and_slide ya quitó la componente normal, conservamos el deslizamiento
		var outgoing := approach + change
		velocity += normal * (outgoing - velocity.dot(normal))
		incoming += normal * change
		if not new_impact:
			continue
		var cooldown := 0.24 if closing >= 6.0 else 0.06
		_hit_cooldowns[key] = cooldown
		if car != null:
			car._hit_cooldowns[get_instance_id()] = cooldown
		_impact_feedback(at, normal, change)
		if closing < 6.0:
			continue
		Sonidos.play_crash(self, closing)
		var damage := (closing - 6.0) * Ajustes.num("coches", "danio_por_choque")
		if car != null:
			# Solo cuenta como culpa del jugador si su coche iba más rápido hacia el otro.
			# Que una patrulla te embista no debe subirte las estrellas
			var player_fault := (_driver_active and -approach >= other_push) or (car.is_player_driven and other_push >= -approach)
			if player_fault and ((_driver_active and car.police_kind != "") or (car.is_player_driven and police_kind != "")):
				Eventos.crimen.emit("chocar_patrulla", at)
			# La parte más ligera del choque sufre un cambio de velocidad mayor
			# Embestir al sospechoso del vigilante daña poco a la patrulla que lo persigue
			var other_share := damage * 1.8 * (1.0 - own_share)
			if flee_from == car:
				other_share *= Ajustes.num("vigilante", "danio_a_la_patrulla")
			car.apply_damage(other_share, _driver_active and (player_fault or car.flee_from == self))
			damage *= 1.8 * own_share
			if car.flee_from == self:
				damage *= Ajustes.num("vigilante", "danio_a_la_patrulla")
			apply_damage(damage, car.is_player_driven and (player_fault or flee_from == car))
		else:
			apply_damage(damage)
		if is_destroyed:
			break


func _impact_feedback(at: Vector3, normal: Vector3, change: float) -> void:
	# Un choque fuerte arruina el derrape en curso
	if change > 3.0:
		_drift_time = 0.0
		_drift_score = 0.0
	if _driver_active and change > 2.0:
		Eventos.impacto.emit(clampf(change / 24.0, 0.0, 1.0))
		if change > 6.0:
			Eventos.alboroto.emit(at, 10.0)
	var lever := at - global_position
	var twist := lever.cross(normal).y / definition.collision_size.z
	_spin = clampf(_spin + twist * change * 0.21, -1.65, 1.65)
	_impact_roll = clampf(normal.dot(global_basis.x) * change * 0.009, -0.11, 0.11)
	_impact_pitch = clampf(normal.dot(-global_basis.z) * change * 0.006, -0.09, 0.09)
	_grip_recovery = maxf(_grip_recovery, minf(change * 0.018, 0.38))


func _contact_person(body: CharacterBody3D, incoming: Vector3, closing: float, normal: Vector3) -> void:
	if closing < 3.5:
		return
	_hit_cooldowns[body.get_instance_id()] = 0.8
	# Un roce lateral transmite sobre todo el impulso perpendicular a la carrocería
	var push := -normal * closing + incoming.slide(normal).limit_length(closing * 0.35)
	if body is PlayerController:
		body.hit_by_vehicle(push, closing)
	elif body.collision_layer != 0:
		body.call("knock_down", push)
		if _driver_active:
			var crime := "atropellar_policia" if body is PoliceOfficer else "atropellar_peaton"
			Eventos.crimen.emit(crime, body.global_position)
		# El peatón caído ya no bloquea la carrocería
		velocity += normal * (incoming.dot(normal) + closing * 0.14 - velocity.dot(normal))


func _tick_cooldowns(delta: float) -> void:
	if _hit_cooldowns.is_empty():
		return
	for key in _hit_cooldowns.keys():
		_hit_cooldowns[key] -= delta
		if _hit_cooldowns[key] <= 0.0:
			_hit_cooldowns.erase(key)


func repair() -> void:
	if is_destroyed:
		return
	health = max_health
	burning = false
	_burn_time = 0.0
	if _fire != null:
		_fire.queue_free()
		_fire = null
	if _smoke != null:
		_smoke.queue_free()
		_smoke = null
	_damaged_by_player = false


## Pinta la carrocería de otro color. Solo cambia los materiales de pintura de los modelos detallados.
## Devuelve falso si el modelo lleva la pintura dentro de una textura y no se puede cambiar.
func repaint(color: Color) -> bool:
	var swapped: Dictionary[Material, Material] = {}
	for mesh: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var material := mesh.mesh.surface_get_material(surface) as BaseMaterial3D
			if material == null or not _is_main_paint(material):
				continue
			if not swapped.has(material):
				var copy := material.duplicate() as BaseMaterial3D
				copy.albedo_color = color
				swapped[material] = copy
			mesh.set_surface_override_material(surface, swapped[material])
	if _lejos != null and not swapped.is_empty():
		_lejos.material_override = _pintura_lejos(color)
	return not swapped.is_empty()


func _is_main_paint(material: BaseMaterial3D) -> bool:
	var name := material.resource_name
	if name == "Cobre quemado" or name == "Paint_Base":
		return true
	if not name.begins_with("Paint_"):
		return false
	# En los modelos de dos tonos se cambia el color vivo y se deja el negro o gris de acompañamiento
	if material.albedo_color.s > 0.3 or name == "Paint_White":
		return true
	return false


func apply_damage(amount: float, by_player: bool = false) -> void:
	wake()
	if is_destroyed or amount <= 0.0:
		return
	if by_player:
		_damaged_by_player = true
	elif is_instance_valid(flee_from):
		# El sospechoso que huye apenas se daña con sus propios choques: lo detienes tú
		amount *= 0.2
	if burning:
		# Más golpes o balas sobre un coche en llamas adelantan la explosión
		_burn_time += amount * 0.01
		return
	health -= amount
	if health < max_health * 0.35:
		_start_smoke()
	if health <= 0.0:
		_ignite()


## Segundos que le quedan a un coche en llamas antes de explotar
func fuse_left() -> float:
	return maxf(0.0, Ajustes.num("coches", "segundos_fuego") - _burn_time)


## Las llamas crecen y suben más rápido mientras se acaba la mecha
func _grow_fire() -> void:
	if _fire == null:
		return
	var fuse := maxf(0.1, Ajustes.num("coches", "segundos_fuego"))
	var progress := clampf(_burn_time / fuse, 0.0, 1.0)
	_fire.scale_amount_min = lerpf(0.5, 1.2, progress)
	_fire.scale_amount_max = lerpf(1.1, 2.6, progress)
	_fire.initial_velocity_max = lerpf(3.2, 6.5, progress)


## Un coche sin vida arde unos segundos antes de explotar, como aviso para bajarse
func _ignite() -> void:
	health = 0.0
	burning = true
	_burn_time = 0.0
	if Ajustes.num("coches", "segundos_fuego") <= 0.0:
		_explode()
		return
	_start_smoke()
	_fire = CPUParticles3D.new()
	_fire.amount = 26
	_fire.lifetime = 0.55
	_fire.direction = Vector3.UP
	_fire.spread = 25.0
	_fire.initial_velocity_min = 1.8
	_fire.initial_velocity_max = 3.2
	_fire.gravity = Vector3(0.0, 1.5, 0.0)
	_fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_fire.emission_box_extents = Vector3(definition.collision_size.x * 0.3, 0.05, definition.collision_size.z * 0.12)
	_fire.scale_amount_min = 0.5
	_fire.scale_amount_max = 1.1
	var flame := SphereMesh.new()
	flame.radius = 0.28
	flame.height = 0.56
	flame.radial_segments = 6
	flame.rings = 3
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	flame.material = material
	_fire.mesh = flame
	var heat := Gradient.new()
	heat.set_color(0, Color(1.0, 0.85, 0.35, 0.95))
	heat.add_point(0.45, Color(1.0, 0.42, 0.08, 0.85))
	heat.set_color(heat.get_point_count() - 1, Color(0.35, 0.1, 0.05, 0.0))
	_fire.color_ramp = heat
	_fire.position = Vector3(0.0, definition.collision_size.y * 0.75, -definition.collision_size.z * 0.32)
	add_child(_fire)
	if _smoke != null:
		_smoke.amount = 34
		var dark := Gradient.new()
		dark.set_color(0, Color(0.08, 0.08, 0.08, 0.8))
		dark.set_color(1, Color(0.2, 0.2, 0.2, 0.0))
		_smoke.color_ramp = dark
	ignited.emit()


## Se va al fondo: queda inservible, sin fuego ni explosión
func hundir() -> void:
	if not is_destroyed:
		hundido = true
		_explode()


func _explode() -> void:
	wake()
	health = 0.0
	is_destroyed = true
	burning = false
	if _fire != null:
		_fire.queue_free()
		_fire = null
	if _skid_audio != null:
		_skid_audio.stop()
	if _siren_audio != null:
		_siren_audio.stop()
	if _engine_audio != null:
		_engine_audio.stop()
	traffic_route.clear()
	for light in _siren:
		light.visible = false
	if hundido:
		if _smoke != null:
			_smoke.queue_free()
			_smoke = null
		Sonidos.chapuzon(self, 1.0)
		if police_kind != "" and _damaged_by_player:
			Eventos.crimen.emit("destruir_patrulla", global_position)
		Eventos.coche_destruido.emit(self)
		return
	var burnt := StandardMaterial3D.new()
	burnt.albedo_color = Color(0.05, 0.045, 0.04, 0.82)
	burnt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	burnt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for mesh: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = burnt
	Effects.explosion(get_parent(), global_position + Vector3.UP)
	if police_kind != "" and _damaged_by_player:
		Eventos.crimen.emit("destruir_patrulla", global_position)
	Eventos.coche_destruido.emit(self)
	Eventos.explosion.emit(global_position)


func _start_smoke() -> void:
	if _smoke != null:
		return
	_smoke = CPUParticles3D.new()
	_smoke.amount = 20
	_smoke.lifetime = 1.6
	_smoke.direction = Vector3.UP
	_smoke.spread = 20.0
	_smoke.initial_velocity_min = 1.5
	_smoke.initial_velocity_max = 2.5
	_smoke.gravity = Vector3(0.0, 0.4, 0.0)
	_smoke.scale_amount_min = 0.6
	_smoke.scale_amount_max = 1.4
	var puff := SphereMesh.new()
	puff.radius = 0.35
	puff.height = 0.7
	puff.radial_segments = 6
	puff.rings = 3
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	puff.material = material
	_smoke.mesh = puff
	var fade := Gradient.new()
	fade.set_color(0, Color(0.28, 0.28, 0.28, 0.65))
	fade.set_color(1, Color(0.35, 0.35, 0.35, 0.0))
	_smoke.color_ramp = fade
	_smoke.position = Vector3(0.0, definition.collision_size.y * 0.8, -definition.collision_size.z * 0.3)
	add_child(_smoke)


func make_police(kind: String) -> void:
	wake()
	police_kind = kind
	if police_kind != "" and not is_destroyed and _siren_audio == null:
		_siren_audio = Sonidos.start_loop(self, "sirena", 28.0)
	traffic_route.clear()
	add_to_group("police_cars")
	var tint: Color = POLICE_TINTS.get(kind, Color.WHITE)
	var roja := _body.find_child("SirenaRoja", true, false) as MeshInstance3D
	if roja != null:
		# La torreta ya viene en el modelo
		_siren = [roja, _body.find_child("SirenaAzul", true, false) as MeshInstance3D]
		return
	if tint != Color.WHITE and _lejos == null:
		for mesh: MeshInstance3D in visual.find_children("*", "MeshInstance3D", true, false):
			for surface in mesh.get_surface_override_material_count():
				var material := mesh.get_active_material(surface)
				if material is BaseMaterial3D:
					var copy := material.duplicate() as BaseMaterial3D
					copy.albedo_color = copy.albedo_color * tint
					mesh.set_surface_override_material(surface, copy)
	for index in range(2):
		var light := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.45, 0.14, 0.28)
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = SIREN_RED if index == 0 else SIREN_BLUE
		box.material = material
		light.mesh = box
		light.position = Vector3(-0.28 + float(index) * 0.56, definition.collision_size.y + 0.04, 0.15)
		_body.add_child(light)
		_siren.append(light)


func _set_player_siren(enabled: bool) -> void:
	wake()
	_player_siren = enabled
	if enabled:
		add_to_group("player_sirens")
	else:
		remove_from_group("player_sirens")
	if _siren_audio != null:
		if enabled:
			_siren_audio.play()
		else:
			_siren_audio.stop()
	for light in _siren:
		light.visible = enabled


func _update_siren(delta: float) -> void:
	if _siren.is_empty() or is_destroyed or leaving or (police_kind == "" and not _player_siren):
		return
	_siren_time += delta
	var phase := int(_siren_time * 6.0) % 2
	_siren[0].visible = phase == 0
	_siren[1].visible = phase == 1


func deploy() -> void:
	deployed = true
	crew_deployed_once = true


func resume_pursuit() -> void:
	wake()
	deployed = false
	leaving = false
	traffic_route.clear()
	if _siren_audio != null and not _siren_audio.playing:
		_siren_audio.play()


func take_control() -> void:
	wake()
	stopping_for_entry = false
	leaving = false
	_horn_time = 0.0
	if police_kind != "":
		Eventos.crimen.emit("robar_patrulla", global_position)
		police_kind = ""
		_set_player_siren(false)
		deployed = false
		pursuit_target = null
		remove_from_group("police_cars")
	_driver_active = true
	if not is_destroyed:
		if _skid_audio == null:
			_skid_audio = Sonidos.create_tires(self)
			if _skid_audio != null:
				_skid_volume_db = _skid_audio.volume_db
		if _engine_audio == null:
			_engine_audio = Sonidos.start_loop(self, "motor", 8.0)
			if _engine_audio != null:
				_engine_volume_db = _engine_audio.volume_db
		elif not _engine_audio.playing:
			_engine_audio.play()
		if _engine_audio != null:
			_engine_audio.pitch_scale = 0.72
			_engine_audio.volume_db = _engine_volume_db - 7.0
	traffic_route.clear()


func park(coast := false) -> void:
	_driver_active = false
	_set_player_siren(false)
	if _engine_audio != null:
		_engine_audio.stop()
	if not coast:
		velocity = Vector3.ZERO
		signed_speed = 0.0
	_reset_handling()


func _reset_handling() -> void:
	_traffic_clear = false
	_traffic_elapsed = 0.0
	gear = 1
	_shift_time = 0.0
	_brake_linger = 0.0
	_set_brake_lights(false)
	_loose_ground = 0.0
	skid_intensity = 0.0
	if _skid_audio != null:
		_skid_audio.stop()
	_spin = 0.0
	_steering = 0.0
	_curvature = 0.0
	_impact_roll = 0.0
	_impact_pitch = 0.0
	_body_pitch = 0.0
	_stunt_pitch = 0.0
	_brake_hold = 0.0
	_grip_recovery = 0.0
	for hub in _hubs:
		hub.rotation.y = 0.0
	_align_to_surface()
	_body.rotation = Vector3(_surface_pitch, 0.0, _surface_roll)


func recover() -> bool:
	wake()
	var destination := _spawn
	var found := false
	var space := get_world_3d().direct_space_state
	for shift: float in [0.0, 6.0, -6.0, 12.0, -12.0]:
		destination.origin = _spawn.origin + _spawn.basis.z * shift
		var at := destination.origin
		destination.origin.y = CityGrid.surface_y(at.x, at.z, _spawn.origin.y) + 0.65
		_clearance.transform = Transform3D(_spawn.basis, destination.origin + Vector3.UP * (definition.collision_size.y * 0.5 + 0.11))
		if space.intersect_shape(_clearance, 1).is_empty():
			found = true
			break
	if not found:
		return false
	global_transform = destination
	velocity = Vector3.ZERO
	signed_speed = 0.0
	_reset_handling()
	_hit_cooldowns.clear()
	_traffic_reverse = 0.0
	_traffic_reverse_cooldown = 0.0
	_traffic_pass_retry = 0.0
	_traffic_wait = 0.0
	_traffic_stuck = 0.0
	_crossing_scan_time = 0.0
	_near_crossings.clear()
	_pass_points.clear()
	_reverse_time = 0.0
	_stuck_time = 0.0
	_route_index = route_start_index
	reset_physics_interpolation()
	return true
