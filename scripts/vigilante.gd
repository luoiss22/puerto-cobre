extends Node3D

# Misión de vigilante: en una patrulla robada y sin estrellas, Num 8 marca a un sospechoso
# que huye por la ciudad. Choca su coche hasta que se rinda. Cada arresto sube el nivel,
# paga más y el siguiente sospechoso aparece solo.

const RECORD_PATH := "user://puerto_cobre_record.cfg"
const ESCAPE_DISTANCE := 230.0
const ESCAPE_SECONDS := 7.0
const NEXT_DELAY := 3.0

signal paid(amount: int)

var active := false
var level := 1
var arrests := 0
var earned := 0
var best_level := 0
var remaining := 0.0
var _suspect: DriveableCar
var _away_time := 0.0
var _start_health := 1000.0
var _next_time := 0.0
var _arrow := MeshInstance3D.new()
var _label := Label3D.new()


func _ready() -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.55
	cone.height = 1.1
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color("ff4d3d")
	cone.material = paint
	_arrow.mesh = cone
	_arrow.rotation_degrees.x = 180.0
	_arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_arrow)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.position.y = -1.0
	_label.pixel_size = 0.012
	_label.font = preload("res://assets/fonts/barlow-condensed.ttf")
	_label.font_size = 48
	_label.outline_size = 10
	_label.modulate = paint.albedo_color
	_label.text = "SOSPECHOSO"
	_arrow.add_child(_label)
	_label.rotation_degrees.x = 180.0
	top_level = true
	hide()
	var record := ConfigFile.new()
	if record.load(RECORD_PATH) == OK:
		best_level = int(record.get_value("vigilante", "mejor_nivel", 0))


static func can_use(car: DriveableCar) -> bool:
	return car != null and car.has_police_lights()


func start(car: DriveableCar, stars: int) -> String:
	if stars > 0:
		return "Pierde las estrellas antes de hacer de vigilante"
	active = true
	level = 1
	arrests = 0
	earned = 0
	return _new_suspect(car)


func _new_suspect(car: DriveableCar) -> String:
	_suspect = _pick_suspect(car.global_position)
	if _suspect == null:
		return _end("No hay sospechosos cerca   ·   Vigilante terminado")
	_suspect.flee_from = car
	_suspect.traffic_route = PackedVector3Array()
	_suspect.leaving = false
	_suspect.max_health = 1000.0
	_suspect.health = 1000.0 * (0.55 + 0.05 * minf(level, 6.0))
	_start_health = _suspect.health
	remaining = Ajustes.num("vigilante", "segundos_base") + 10.0 * minf(level, 6.0)
	_away_time = 0.0
	_next_time = 0.0
	show()
	return "Vigilante nivel %d   ·   Choca al sospechoso hasta que se rinda" % level


func _pick_suspect(from: Vector3) -> DriveableCar:
	var best: DriveableCar = null
	var best_score := INF
	for node in get_tree().get_nodes_in_group("driveable_cars"):
		var other := node as DriveableCar
		if other == null or other.is_destroyed or other.burning or other.is_player_driven or other.police_kind != "":
			continue
		if other.traffic_route.is_empty() or other.has_police_lights():
			continue
		var distance := Vector2(other.global_position.x - from.x, other.global_position.z - from.z).length()
		if distance < 45.0 or distance > 170.0:
			continue
		# Prefiere un coche a media distancia, ni encima ni perdido
		var score := absf(distance - 90.0) + randf() * 25.0
		if score < best_score:
			best_score = score
			best = other
	return best


func update(car: DriveableCar, stars: int, delta: float) -> String:
	if not active:
		return ""
	if stars > 0:
		return _end("Te busca la policía   ·   Vigilante cancelado")
	if _next_time > 0.0:
		_next_time -= delta
		if _next_time <= 0.0:
			return _new_suspect(car)
		return ""
	if not is_instance_valid(_suspect):
		return _end("El sospechoso desapareció   ·   Vigilante terminado")
	remaining -= delta
	var surrender := Ajustes.num("vigilante", "vida_para_rendirse")
	var distance := Vector2(_suspect.global_position.x - car.global_position.x, _suspect.global_position.z - car.global_position.z).length()
	var close := distance <= Ajustes.num("vigilante", "distancia_para_detener")
	if _suspect.is_destroyed or _suspect.burning:
		if close:
			return _arrest(car)
		# Se estrelló lejos de ti: no hay arresto, sale otro sospechoso
		_release_suspect()
		_next_time = NEXT_DELAY
		hide()
		return "El sospechoso se estrelló lejos de ti   ·   Buscando a otro"
	if _suspect.health <= _suspect.max_health * surrender and close:
		return _arrest(car)
	global_position = _suspect.global_position + Vector3.UP * (_suspect.definition.collision_size.y + 2.4)
	_away_time = _away_time + delta if distance > ESCAPE_DISTANCE else 0.0
	if _away_time > ESCAPE_SECONDS:
		_release_suspect()
		return _end("El sospechoso se escapó   ·   Llegaste al nivel %d" % level)
	if remaining <= 0.0:
		_release_suspect()
		return _end("Se acabó el tiempo   ·   Llegaste al nivel %d" % level)
	return ""


func _arrest(car: DriveableCar) -> String:
	if not car.is_destroyed and not car.burning:
		car.health = minf(car.max_health, car.health + car.max_health * Ajustes.num("vigilante", "reparacion_por_arresto"))
	var prize := int(Ajustes.num("vigilante", "premio_base") + Ajustes.num("vigilante", "premio_por_nivel") * float(level - 1))
	_release_suspect()
	arrests += 1
	earned += prize
	paid.emit(prize)
	if level > best_level:
		best_level = level
		_save_record()
	level += 1
	_next_time = NEXT_DELAY
	hide()
	return "Sospechoso detenido   ·   +$%d   ·   Patrulla reparada un poco" % prize


func _release_suspect() -> void:
	if is_instance_valid(_suspect):
		_suspect.flee_from = null
	_suspect = null


func stop(reason: String) -> String:
	if not active:
		return ""
	_release_suspect()
	return _end(reason)


func _end(reason: String) -> String:
	active = false
	_next_time = 0.0
	hide()
	if arrests > 0:
		return "%s   ·   %d arrestos   ·   $%d" % [reason, arrests, earned]
	return reason


func _save_record() -> void:
	var record := ConfigFile.new()
	record.load(RECORD_PATH)
	record.set_value("vigilante", "mejor_nivel", best_level)
	record.save(RECORD_PATH)


func status(spot: Vector3) -> String:
	if _next_time > 0.0:
		return "VIGILANTE  ·  NIVEL %d  ·  BUSCANDO SOSPECHOSO" % level
	if not is_instance_valid(_suspect):
		return ""
	var distance := Vector2(_suspect.global_position.x - spot.x, _suspect.global_position.z - spot.z).length()
	var floor_health := _suspect.max_health * Ajustes.num("vigilante", "vida_para_rendirse")
	var left := clampf((_suspect.health - floor_health) / maxf(_start_health - floor_health, 1.0), 0.0, 1.0)
	return "VIGILANTE  ·  NIVEL %d  ·  %d m  ·  RESISTENCIA %d%%  ·  %d s" % [level, roundi(distance), roundi(left * 100.0), ceili(maxf(remaining, 0.0))]


func suspect_position() -> Vector3:
	return _suspect.global_position if is_instance_valid(_suspect) else Vector3.INF
