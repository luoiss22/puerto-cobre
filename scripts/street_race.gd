extends Node3D
## Carrera contra reloj. La salida es una bandera fija en la avenida del sur;
## el circuito pasa por cruceros de la ciudad y siempre es el mismo, así el
## mejor tiempo se puede comparar entre partidas.

const RECORD_PATH := "user://puerto_cobre_record.cfg"
const START_RADIUS := 6.0
const GATE_RADIUS := 9.0
const CHECKPOINTS := 10
const COUNTDOWN := 3.0

enum Phase { IDLE, COUNTDOWN, RACING }

signal paid(amount: int)

var phase := Phase.IDLE
var elapsed := 0.0
var best_time := 0.0
var par_time := 0.0
var _gates: Array[Vector3] = []
var _gate := 0
var _countdown := 0.0
var _car: DriveableCar
var _start_ring := MeshInstance3D.new()
var _start_label := Label3D.new()
var _gate_ring := MeshInstance3D.new()
var _gate_label := Label3D.new()
var _warned := false

## Con un circuito propio (vuelta cerrada) la salida y los puntos salen de él, no de la cuadrícula
var circuito := PackedVector2Array()
var vueltas := 2
var salida := Vector2.ZERO
var clave := "carrera"

var active: bool:
	get:
		return phase != Phase.IDLE


func _ready() -> void:
	var half := CityGrid.half_extent()
	# En el carril norte de la avenida del sur, mirando al oeste, a media cuadra
	position = CityGrid.lift(Vector3(CityGrid.PITCH * 1.5, 0.12, half - 3.6))
	if circuito.is_empty():
		_build_course()
	else:
		position = CityGrid.lift(Vector3(salida.x, 0.12, salida.y))
		_build_circuit()
	_start_ring.mesh = _ring_mesh(START_RADIUS, Color("f4ead6"))
	_start_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_start_ring)
	_start_ring.global_basis = _road_tilt(global_position, START_RADIUS)
	_setup_label(_start_label, "CARRERA" if circuito.is_empty() else "AUTÓDROMO", Color("f4ead6"))
	add_child(_start_label)
	_gate_ring.mesh = _ring_mesh(GATE_RADIUS, Color("7fe0ff"))
	_gate_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_gate_ring.top_level = true
	_gate_ring.hide()
	add_child(_gate_ring)
	_setup_label(_gate_label, "", Color("7fe0ff"))
	_gate_label.top_level = true
	_gate_label.hide()
	add_child(_gate_label)
	var record := ConfigFile.new()
	if record.load(RECORD_PATH) == OK:
		best_time = float(record.get_value(clave, "mejor_tiempo", 0.0))


func _build_course() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = Ajustes.entero("mapa", "semilla") + 977
	var roads := CityGrid.roads()
	var last := roads.size() - 1
	# Cruceros como índices de la cuadrícula; empieza en el crucero al oeste de la salida
	var node := Vector2i(roads.find(CityGrid.PITCH), last)
	if node.x < 0:
		node.x = last / 2
	var heading := Vector2i(-1, 0)
	var visited := {node: true}
	var length := global_position.distance_to(CityGrid.lift(Vector3(roads[node.x], 0.12, roads[node.y])))
	_gates.clear()
	_gates.append(CityGrid.lift(Vector3(roads[node.x], 0.12, roads[node.y])))
	for step in CHECKPOINTS - 1:
		var options: Array[Vector2i] = []
		for turn: Vector2i in [heading, Vector2i(heading.y, -heading.x), Vector2i(-heading.y, heading.x)]:
			var next := node + turn
			if next.x < 0 or next.y < 0 or next.x > last or next.y > last or visited.has(next):
				continue
			var middle := Vector2(roads[node.x] + roads[next.x], roads[node.y] + roads[next.y]) * 0.5
			if StreetPlan.zone(middle) != StreetPlan.GRID:
				continue
			options.append(turn)
			# Ir derecho pesa más que dar vuelta, para tener rectas
			if turn == heading:
				options.append(turn)
		if options.is_empty():
			break
		heading = options[rng.randi() % options.size()]
		node += heading
		visited[node] = true
		_gates.append(CityGrid.lift(Vector3(roads[node.x], 0.12, roads[node.y])))
		length += CityGrid.PITCH
	par_time = roundf(length / 16.0 + float(_gates.size()) * 0.8 + 3.0)


## Un punto cada 65 metros de pista, empezando después de la salida
func _build_circuit() -> void:
	var total := 0.0
	var points: Array[Vector2] = []
	var walked := 0.0
	var first := 0
	for i in circuito.size():
		if circuito[i].distance_squared_to(salida) < circuito[first].distance_squared_to(salida):
			first = i
	var n := circuito.size()
	for k in n:
		var a := circuito[(first + k) % n]
		var b := circuito[(first + k + 1) % n]
		total += a.distance_to(b)
		walked += a.distance_to(b)
		if walked >= 65.0:
			points.append(b)
			walked = 0.0
	if points[-1].distance_to(salida) < 30.0:
		points.pop_back()
	_gates.clear()
	for lap in vueltas:
		for p in points:
			_gates.append(CityGrid.lift(Vector3(p.x, 0.12, p.y)))
		_gates.append(global_position if is_inside_tree() else position)
	par_time = roundf(total * vueltas / 17.0 + 4.0)


func _setup_label(label: Label3D, text: String, color: Color) -> void:
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 3.6
	label.pixel_size = 0.012
	label.font = preload("res://assets/fonts/barlow-condensed.ttf")
	label.font_size = 54
	label.outline_size = 10
	label.modulate = color


func _ring_mesh(radius: float, color: Color) -> TorusMesh:
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius - 0.32
	mesh.outer_radius = radius
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = color
	mesh.material = paint
	return mesh


func start_position() -> Vector3:
	return global_position


func next_gate() -> Vector3:
	return _gates[mini(_gate, _gates.size() - 1)] if not _gates.is_empty() else global_position


## Se llama cada cuadro de física mientras el jugador conduce y no hay otra chamba.
## Devuelve un aviso o texto vacío.
func update(car: DriveableCar, busy: bool, delta: float) -> String:
	match phase:
		Phase.IDLE:
			var near := _flat_distance(car.global_position, global_position) < START_RADIUS
			if not near:
				_warned = false
				return ""
			if car.ground_speed > 2.0:
				if _warned:
					return ""
				_warned = true
				return "Frena en la bandera para empezar la carrera"
			if busy:
				return ""
			_begin(car)
			return "Carrera de %d puntos   ·   Tiempo a vencer %s%s" % [_gates.size(), _clock(par_time), ("   ·   Tu récord " + _clock(best_time)) if best_time > 0.0 else ""]
		Phase.COUNTDOWN:
			_countdown -= delta
			if _countdown <= 0.0:
				phase = Phase.RACING
				car.input_locked = false
				Sonidos.play_horn(car)
			return ""
		Phase.RACING:
			elapsed += delta
			if _flat_distance(car.global_position, _gates[_gate]) > GATE_RADIUS:
				return ""
			_gate += 1
			if _gate >= _gates.size():
				return _finish(car)
			_show_gate()
			return ""
	return ""


func countdown_text() -> String:
	if phase != Phase.COUNTDOWN:
		return ""
	return str(ceili(_countdown)) if _countdown > 0.0 else ""


func _begin(car: DriveableCar) -> void:
	_car = car
	phase = Phase.COUNTDOWN
	_countdown = COUNTDOWN
	elapsed = 0.0
	_gate = 0
	car.input_locked = true
	_start_ring.hide()
	_start_label.hide()
	_show_gate()


func _show_gate() -> void:
	var spot := _gates[_gate]
	_gate_ring.global_position = spot
	_gate_ring.global_basis = _road_tilt(spot, GATE_RADIUS)
	_gate_label.global_position = spot + Vector3.UP * 3.6
	_gate_label.text = "META" if _gate == _gates.size() - 1 else "%d / %d" % [_gate + 1, _gates.size()]
	_gate_ring.reset_physics_interpolation()
	_gate_label.reset_physics_interpolation()
	_gate_ring.show()
	_gate_label.show()


func _finish(car: DriveableCar) -> String:
	var time := elapsed
	_reset()
	var message := "META   ·   %s" % _clock(time)
	if time <= par_time:
		var pay := Ajustes.entero("cartera", "premio_carrera") + roundi((par_time - time) * 10.0)
		paid.emit(pay)
		message += "   ·   Venciste el tiempo   ·   +$%d" % pay
	else:
		message += "   ·   Te faltaron %.1f s para el tiempo a vencer" % (time - par_time)
	if best_time <= 0.0 or time < best_time:
		best_time = time
		_save_record()
		message += "   ·   Récord nuevo"
	return message


## Termina la carrera sin premio. Devuelve true si había una en curso.
func cancel() -> bool:
	if phase == Phase.IDLE:
		return false
	_reset()
	return true


func _reset() -> void:
	if phase == Phase.COUNTDOWN and is_instance_valid(_car):
		_car.input_locked = false
	phase = Phase.IDLE
	_car = null
	_gate_ring.hide()
	_gate_label.hide()
	_start_ring.show()
	_start_label.show()
	_warned = true


func status(spot: Vector3) -> String:
	if phase == Phase.COUNTDOWN:
		return "CARRERA   ·   PREPÁRATE"
	return "CARRERA   ·   %d / %d     ·     %d m     ·     %s / %s" % [_gate + 1, _gates.size(), roundi(_flat_distance(spot, _gates[_gate])), _clock(elapsed), _clock(par_time)]


func _clock(seconds: float) -> String:
	var whole := floori(seconds)
	return "%d:%02d.%d" % [whole / 60, whole % 60, floori(fmod(seconds, 1.0) * 10.0)]


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _save_record() -> void:
	var record := ConfigFile.new()
	record.load(RECORD_PATH)
	record.set_value(clave, "mejor_tiempo", snappedf(best_time, 0.1))
	if record.save(RECORD_PATH) != OK:
		push_warning("No se pudo guardar el récord de la carrera en " + RECORD_PATH)


## El aro va pegado a la calle: en una cuesta, plano, una orilla quedaba en el aire
func _road_tilt(at: Vector3, radius: float) -> Basis:
	var h := func(dx: float, dz: float) -> float:
		return CityGrid.lift(Vector3(at.x + dx, 0.0, at.z + dz)).y
	var sx: float = (h.call(radius, 0.0) - h.call(-radius, 0.0)) / (2.0 * radius)
	var sz: float = (h.call(0.0, radius) - h.call(0.0, -radius)) / (2.0 * radius)
	var normal := Vector3(-sx, 1.0, -sz).normalized()
	return Basis(Quaternion(Vector3.UP, normal))
