extends Node3D

## Contenido de los cinco barrios con trazo propio (StreetLayouts): fachadas, plazas,
## mobiliario, vegetación, el dren con sus puentes y las mansiones de las Lomas.
## Los modelos de kit se dibujan con MultiMesh por sector (KitBatch) y comparten un
## solo material. Lo hecho por código va junto en un GeoBatch por barrio.

const Neighborhoods := preload("res://scripts/neighborhoods.gd")
const SURFACE_SHADER: Shader = preload("res://shaders/surface.gdshader")

const COLONIAL := ["e8b04a", "c75d3f", "f2e3c6", "7fa7a1", "d98b5f", "f0d8a8", "a8473a", "e6c27a"]
const LOMA := ["e94f37", "f6c445", "3f88c5", "44bba4", "e78fb3", "f39237", "8e5bb5", "f4f1de"]
const POPULAR := ["f08a7e", "ffd166", "3cc9a0", "2a8fbd", "ef6f8f", "c9cba3", "f4a259", "b4a7d6"]

var _kits := KitBatch.new()
var _g: GeoBatch
var _buildings: Neighborhoods
var _rng := RandomNumberGenerator.new()
var _drawn: Array[GeometryInstance3D] = []
## Árboles de Quaternius para laderas y jardines
const TREES := ["fresno_3", "fresno_4", "fresno_5", "fresno_5", "tabachin_1", "tabachin_3", "tabachin_4", "tabachin_5"]
var _palms: Array[Vector3]
const ColonialBarrios := preload("res://scripts/colonial_barrios.gd")
var _colonial: ColonialBarrios
var _lawn_material: ShaderMaterial


func build(palms: Array[Vector3], buildings: Neighborhoods) -> void:
	add_to_group("city_buildings")
	_buildings = buildings
	_palms = palms
	_rng.seed = Ajustes.entero("mapa", "semilla") * 31 + 5
	if ColonialMundo.actual != null:
		_colonial = ColonialBarrios.new(ColonialMundo.actual, self)
	for zone in StreetPlan.active:
		_g = GeoBatch.new()
		match zone:
			StreetPlan.HISTORICO:
				_historico()
			StreetPlan.CERRO:
				_cerro()
			StreetPlan.POPULAR:
				_popular()
			StreetPlan.FABRIL:
				_fabril()
			StreetPlan.LOMAS:
				_lomas()
			StreetPlan.COAST:
				_malecon()
			_:
				if _colonial != null:
					_colonial_extra(zone)
				continue
		# Plazas, puentes, escalinatas y letreros se ven desde lejos; los descarta la cámara
		_g.commit(self, 0.0, true)
	if _colonial != null and Ensanche.enabled:
		_g = GeoBatch.new()
		var panoramica := preload("res://scripts/panoramica.gd").new(ColonialMundo.actual, self, _colonial)
		panoramica.build()
		_colonial.canada(panoramica.reservas)
		_colonial.valle()
		preload("res://scripts/seis_lugares.gd").new(self).build()
		preload("res://scripts/verdor.gd").new(self).build()
		_g.commit(self, 0.0, true)
	_drawn.append_array(_kits.commit(self, 95.0, 190.0))
	for item in _drawn:
		item.set_meta("small", item.visibility_range_end < 100.0)
	refresh_draw_distance()


func _colonial_extra(zone: int) -> void:
	match zone:
		StreetPlan.ROTONDA:
			_colonial.glorieta()
		StreetPlan.HILLS:
			_colonial.curvas()
		StreetPlan.ARENA:
			_colonial.estadio()
		StreetPlan.PORT:
			_colonial.patios_aduana()


## Misma distancia de dibujo que los demás edificios; el perfil Rendimiento la acorta
func refresh_draw_distance() -> void:
	var distance := maxf(0.0, Ajustes.num("mapa", "distancia_dibujo"))
	if Ajustes.profile == Ajustes.Profile.PERFORMANCE:
		distance = minf(distance, 145.0) if distance > 0.0 else 145.0
	for item in _drawn:
		if not is_instance_valid(item):
			continue
		if item.get_meta("small", false):
			item.visibility_range_end = minf(95.0, distance * 0.65) if distance > 0.0 else 95.0
		else:
			item.visibility_range_end = distance + 40.0 if distance > 0.0 else 0.0
		item.visibility_range_end_margin = 10.0


# --- Utilidades ---------------------------------------------------------------------------

func _kit_size(id: String) -> Vector2:
	var size := KitCatalog.size(id)
	return Vector2(size.x, size.z)


## Alturas mínima y máxima del terreno bajo una planta girada
func _bounds(center: Vector2, size: Vector2, yaw: float) -> Vector2:
	var result := Vector2(INF, -INF)
	for sx: float in [-0.5, 0.0, 0.5]:
		for sz: float in [-0.5, 0.0, 0.5]:
			var local := Vector2(sx * size.x, sz * size.y)
			var p := center + Vector2(cos(yaw), -sin(yaw)) * local.x + Vector2(sin(yaw), cos(yaw)) * local.y
			var h := CityGrid.ground_y(p.x, p.y)
			result.x = minf(result.x, h)
			result.y = maxf(result.y, h)
	return result


## Edificio de kit sobre su zócalo. El portal deja libre la arcada del frente.
## `stepped` asienta la casa en el punto más alto, como en la loma; si no, se entierra
## un poco cuesta arriba para que el zócalo no crezca tanto.
func _house(id: String, center: Vector2, yaw: float, size: Vector2, paint: Color, stone := Color("9a8a76"), stepped := false) -> void:
	var heights := _bounds(center, size, yaw)
	if not stepped:
		heights.y = maxf(heights.y - 1.1, lerpf(heights.x, heights.y, 0.45))
	# Cada casa sale un poco más angosta o más alta que su modelo; nunca más ancha que el lote
	var stretch := Vector3(_rng.randf_range(0.93, 1.0), _rng.randf_range(0.94, 1.12), _rng.randf_range(0.95, 1.0))
	if id.begins_with("portal_") or id == "templo":
		stretch = Vector3.ONE
	var base := Transform3D(Basis(Vector3.UP, yaw), Vector3(center.x, heights.y + 0.06, center.y))
	_kits.add(id, Transform3D(base.basis.scaled_local(stretch), base.origin), paint)
	var full := KitCatalog.size(id) * stretch
	var depth := full.z
	var offset := 0.0
	if id.begins_with("portal_"):
		depth -= 3.1
		offset = -1.55
	_kits.collider(Vector3(full.x, full.y, depth), base.translated_local(Vector3(0, full.y * 0.5, offset)))
	if full.y > 6.0 and full.x > 8.0:
		_kits.occluder(Vector3(full.x, full.y, depth) * 0.9, base.translated_local(Vector3(0, full.y * 0.5, offset)))
	var drop := heights.y - heights.x
	if drop > 0.1:
		# El zócalo baja hasta el punto más bajo: en la loma las casas quedan escalonadas.
		# Va en el mismo sector que la casa para que se apaguen juntos a la distancia.
		var block := Vector3(full.x + 0.3, drop + 0.4, full.z + 0.3)
		var footing := Transform3D(base.basis * Basis.from_scale(block), base.origin - Vector3(0, drop + 0.4, 0))
		_kits.add("zocalo", footing, stone)
		_kits.collider(block, base.translated_local(Vector3(0, -block.y * 0.5, 0)))


## Si el mismo modelo ya quedó a menos de REPEAT_GAP metros, cambia a otro del
## mismo grupo que quepa en el lote, para que la calle no repita fachadas
const REPEAT_GAP := 34.0
var _recent: Array = []

func _varied(id: String, pool: Array, p: Vector2, lot: Vector2) -> String:
	var choice := id
	if _near_same(choice, p):
		var options := pool.duplicate()
		# Con la semilla del mapa: Array.shuffle() usa el azar global y las casas cambiaban en cada partida
		for i in range(options.size() - 1, 0, -1):
			var j := _rng.randi_range(0, i)
			var kept: Variant = options[i]
			options[i] = options[j]
			options[j] = kept
		for other: String in options:
			var size := _kit_size(other)
			if other != id and size.x <= lot.x + 0.05 and size.y <= lot.y + 0.05 and not _near_same(other, p):
				choice = other
				break
	_recent.append([choice, p])
	if _recent.size() > 60:
		_recent.pop_front()
	return choice


func _near_same(id: String, p: Vector2) -> bool:
	for item: Array in _recent:
		if item[0] == id and (item[1] as Vector2).distance_to(p) < REPEAT_GAP:
			return true
	return false


func _paint(palette: Array) -> Color:
	return Color(palette[_rng.randi() % palette.size()])


func _prop(id: String, p: Vector2, yaw := 0.0, scale := 1.0, solid := false, paint := Color(0, 0, 0)) -> void:
	var base := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale), CityGrid.lift(Vector3(p.x, 0.0, p.y)))
	# En una ladera el objeto baja hasta que ninguna orilla quede en el aire
	if CityGrid.deck_y(p.x, p.y) < base.origin.y - 1.0:
		base = KitBatch.settle(id, base, 2.5 if id.begins_with("roca") else 1.2)
	_kits.add(id, base, paint, solid)


func _free_ground(p: Vector2, gap := 1.5) -> bool:
	return StreetPlan.street_distance(p) > StreetPlan.AVENIDA + gap


## Faroles, árboles o bancas en la banqueta de cada calle de un barrio
func _along_streets(area: Rect2, every: float, offset: float, emit: Callable, min_half := 0.0) -> void:
	for index in StreetPlan.segments.size():
		if StreetPlan.flags[index] & (StreetPlan.DECK | StreetPlan.SUNKEN | StreetPlan.GRID_EDGE):
			continue
		var half := StreetPlan.half_widths[index]
		if half < min_half:
			continue
		var edge := StreetPlan.segments[index]
		var a := Vector2(edge.x, edge.y)
		var b := Vector2(edge.z, edge.w)
		if not area.has_point(a) and not area.has_point(b):
			continue
		var length := a.distance_to(b)
		var along := (b - a) / length
		var normal := Vector2(-along.y, along.x)
		var t := every * 0.5
		var side := 1.0
		while t < length:
			var p := a + along * t + normal * side * (half + offset)
			# Lejos de los cruces, donde otra calle pasaría por encima
			if area.has_point(p) and StreetPlan.street_distance(p) > StreetPlan.AVENIDA + offset - 0.6:
				emit.call(p, atan2(-normal.x * side, -normal.y * side))
			t += every
			side = -side


func _lawn(center: Vector2, half: Vector2, lift := 0.06) -> void:
	if _lawn_material == null:
		_lawn_material = ShaderMaterial.new()
		_lawn_material.shader = SURFACE_SHADER
		_lawn_material.set_shader_parameter("base_color", Color("6d8a55"))
		_lawn_material.set_shader_parameter("tile_meters", 5.0)
		_lawn_material.set_shader_parameter("paving", preload("res://assets/city/coast/grass_ground_diff_1k.jpg"))
		_lawn_material.set_shader_parameter("relief", preload("res://assets/city/coast/grass_ground_nor_gl_1k.jpg"))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	CityTerrain.patch(st, center, half, lift, 2.0)
	var grass := MeshInstance3D.new()
	grass.mesh = st.commit()
	grass.material_override = _lawn_material
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	grass.visibility_range_end = 200.0
	add_child(grass)


func _box(size: Vector3, xform: Transform3D, color: String, solid := false) -> void:
	_g.box(size, xform, _g.material(Color(color)), solid)


func _at(p: Vector2, y := 0.0, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), CityGrid.lift(Vector3(p.x, y, p.y)))


func _sign(p: Vector2, yaw: float, caption: String, color := "2f5d68") -> void:
	# Los dos postes quedan en la banqueta o el jardín: si alguno pisa el arroyo, el letrero
	# se recorre hacia afuera de la calle más cercana
	var span := Vector2(cos(yaw), -sin(yaw)) * 1.6
	for step in 24:
		var worst := minf(StreetPlan.street_distance(p - span), minf(StreetPlan.street_distance(p), StreetPlan.street_distance(p + span)))
		if worst >= StreetPlan.AVENIDA + 1.2:
			break
		var near := StreetPlan.nearest_street(p, 20.0, 0)
		if int(near[0]) < 0:
			break
		var away := (p - (near[2] as Vector2))
		p += (away.normalized() if away.length() > 0.01 else Vector2.RIGHT) * 0.5
	var base := _at(p, 0.0, yaw)
	_box(Vector3(0.12, 2.6, 0.12), base.translated_local(Vector3(-1.6, 1.3, 0)), "6d6a63")
	_box(Vector3(0.12, 2.6, 0.12), base.translated_local(Vector3(1.6, 1.3, 0)), "6d6a63")
	_box(Vector3(3.8, 0.9, 0.1), base.translated_local(Vector3(0, 2.4, 0)), color)
	var size := minf(0.42, 3.4 / maxf(1.0, caption.length() * 0.62))
	_g.text(caption, size, 0.02, base.translated_local(Vector3(0, 2.4, 0.06)), _g.material(Color("fff1cb")))


## Árboles y objetos en los patios y huecos que quedaron entre las casas
func _scatter(planner: LotPlanner, area: Rect2, count: int, ids: Array) -> void:
	for i in count:
		var p := Vector2(_rng.randf_range(area.position.x + 5, area.end.x - 5), _rng.randf_range(area.position.y + 5, area.end.y - 5))
		if not _free_ground(p, 1.8):
			continue
		var polygon := LotPlanner.rect_polygon(p, Vector2(2.6, 2.6), 0.0)
		if planner.fits(polygon, 1.8, 3.0):
			var id: String = ids[_rng.randi() % ids.size()]
			_prop(id, p, _rng.randf() * TAU, _rng.randf_range(0.85, 1.15), id.begins_with("contenedor") or id.begins_with("maceta"))
			planner.claim(polygon)


# --- Centro histórico ----------------------------------------------------------------------

func _historico() -> void:
	if _colonial != null:
		_colonial.historico()
		return
	var area: Rect2 = StreetPlan.AREAS[StreetPlan.HISTORICO]
	var planner := LotPlanner.new(area, 101)
	var c := StreetLayouts.PLAZA
	planner.reserve_circle(c, StreetLayouts.PLAZA_HALF * 1.45)
	# El templo cierra el jardín por el norte, del otro lado de la calle
	var temple_size := _kit_size("templo")
	var spot := planner.find_spot(temple_size + Vector2(1, 1), c + Vector2(26, -58), c + Vector2(26, 0), 24.0)
	if not spot.is_empty():
		_house("templo", spot[0], spot[1], temple_size, Color(0, 0, 0), Color("a79377"))
		planner.claim(spot[2])
		# Atrio empedrado frente a la puerta
		var front: Vector2 = spot[0] + Vector2(sin(spot[1]), cos(spot[1])) * (temple_size.y * 0.5 + 3.0)
		_prop("farol_colonial", front + Vector2(cos(spot[1]), -sin(spot[1])) * 5.0, spot[1])
		_prop("farol_colonial", front - Vector2(cos(spot[1]), -sin(spot[1])) * 5.0, spot[1])
	# Portales frente al jardín y casonas en las demás calles
	var paint := func(_id: String) -> Color: return _paint(COLONIAL)
	var portals := ["portal_a", "portal_b", "portal_c"]
	var ring_area := Rect2(c - Vector2.ONE * 42.0, Vector2.ONE * 84.0)
	var ring_planner := LotPlanner.new(ring_area.intersection(area), 102)
	ring_planner.reserve_circle(c, StreetLayouts.PLAZA_HALF * 1.45)
	ring_planner._cells = planner._cells
	ring_planner.fill_frontage(portals, _kit_size, func(id: String, p: Vector2, yaw: float, size: Vector2) -> void:
		_house(id, p, yaw, size, paint.call(id), Color("c4a586")), 0.3, 0.2, StreetPlan.CALLE, StreetPlan.CALLE)
	var homes := ["casona_a", "casona_b", "casona_c", "casona_d", "casona_e"]
	var build_home := func(id: String, p: Vector2, yaw: float, size: Vector2) -> void:
		_house(id, p, yaw, size, paint.call(id), Color("c4a586"))
	planner.fill_frontage(homes, _kit_size, build_home, 0.25, 0.2)
	planner.fill_interior(["casona_b", "casona_d", "loma_b", "loma_c", "loma_a"], _kit_size, build_home, 6.0)
	_scatter(planner, area, 160, ["fresno_5", "tabachin_2", "fresno_3", "maceta_grande", "arbusto_flores"])
	# Jardín de los Portales: prado, andadores en cruz, kiosco, fuentes y laureles
	var h := StreetLayouts.PLAZA_HALF
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_lawn(c + Vector2(sx, sz) * (h * 0.5 + 1.6), Vector2.ONE * (h * 0.5 - 2.4), 0.1)
			_prop("tabachin_1" if (sx + sz) == 0 else "fresno_2", c + Vector2(sx, sz) * (h * 0.5 + 2.0), _rng.randf() * TAU, 1.1)
			_prop("fuente_cuadrada", c + Vector2(sx, sz) * (h - 6.0), 0.0, 0.7, true)
			_prop("farol_colonial", c + Vector2(sx, sz) * 4.6)
	_kiosco(c)
	for i in 8:
		var at := c + Vector2.from_angle(TAU * i / 8.0 + PI / 8.0) * (h - 1.6)
		_prop("farol_colonial", at)
	_bench_ring(c, h - 3.4, 12)
	_along_streets(area, 13.0, 1.1, func(p: Vector2, yaw: float) -> void:
		_prop("farol_colonial", p, yaw))
	_sign(c + Vector2(h + 1.5, h + 1.5), PI * 0.25, "JARDÍN DE LOS PORTALES", "6d2a1f")
	_sign(Vector2(66, -71), PI * 0.5, "CALLEJÓN DEL BESO", "6d2a1f")


## Kiosco de herrería con base octagonal de cantera y techo de lámina
func _kiosco(c: Vector2) -> void:
	var base := _at(c, 0.0)
	var cantera := _g.material(Color("c9a586"))
	var iron := _g.material(Color("2f5c4a"), 0.4, 0.5)
	_g.cyl(6.4, 6.9, 1.4, base.translated_local(Vector3(0, 0.55, 0)), cantera, 8, true)
	for i in 8:
		var at := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0) * 5.9
		_g.cyl(0.14, 0.18, 3.6, base.translated_local(at + Vector3(0, 3.0, 0)), iron, 8, true)
		_g.box(Vector3(4.6, 0.7, 0.06), base.translated_local(at * 0.93 + Vector3(0, 1.7, 0)).rotated_local(Vector3.UP, TAU * i / 8.0 + PI * 0.5), iron)
	_g.cyl(1.5, 7.1, 2.4, base.translated_local(Vector3(0, 5.9, 0)), _g.material(Color("3e7a61"), 0.4, 0.5), 8)
	_g.cyl(0.25, 0.9, 1.2, base.translated_local(Vector3(0, 7.6, 0)), iron, 8)
	# Escalones en las cuatro entradas
	for i in 4:
		var stair := base.rotated_local(Vector3.UP, TAU * i / 4.0)
		_g.box(Vector3(2.6, 0.5, 1.6), stair.translated_local(Vector3(0, 0.25, -7.2)), cantera, true)


func _bench_ring(center: Vector2, radius: float, count: int) -> void:
	for i in count:
		var angle := TAU * (i + 0.5) / count
		var at := center + Vector2.from_angle(angle) * radius
		var facing := center - at
		var base := _at(at, 0.0, atan2(facing.x, facing.y))
		_box(Vector3(2.2, 0.12, 0.6), base.translated_local(Vector3(0, 0.48, 0)), "8c5a36", true)
		_box(Vector3(2.2, 0.55, 0.1), base.translated_local(Vector3(0, 0.8, -0.28)), "8c5a36")
		for side: float in [-0.9, 0.9]:
			_box(Vector3(0.1, 0.45, 0.5), base.translated_local(Vector3(side, 0.22, 0)), "2b2b2b")


# --- La Loma -----------------------------------------------------------------------------

func _cerro() -> void:
	var area: Rect2 = StreetPlan.AREAS[StreetPlan.CERRO]
	var planner := LotPlanner.new(area, 201)
	var peak := StreetLayouts.PEAK
	planner.reserve_circle(peak, 22.0)
	planner.reserve_circle(StreetLayouts.MIRADOR_CANTERA, 13.0)
	var cable := preload("res://scripts/teleferico.gd").new()
	add_child(cable)
	cable.build(planner)
	for flight: Array in StreetPlan.stairs:
		var a: Vector2 = flight[0]
		var b: Vector2 = flight[1]
		for i in 12:
			planner.reserve_circle(a.lerp(b, i / 11.0), 5.0)
	var homes := ["loma_a", "loma_b", "loma_c", "loma_d", "loma_e", "loma_f", "loma_g", "loma_h",
		"loma_i", "loma_j", "loma_k", "loma_l", "loma_m", "loma_n"]
	var build_home := func(id: String, p: Vector2, yaw: float, size: Vector2) -> void:
		if _bounds(p, size, yaw).y - _bounds(p, size, yaw).x < 5.0:
			_house(_varied(id, homes, p, size), p, yaw, size, _paint(LOMA), Color("8f7d66"), true)
	if _colonial != null:
		_colonial.cerro(planner, area)
	else:
		planner.fill_frontage(homes, _kit_size, build_home, 0.3, 0.1)
		planner.fill_interior(homes, _kit_size, build_home, 9.0)
	for flight: Array in CityGrid.flights:
		_stairs(flight)
	_mirador(peak)
	# Laderas con huizaches, nopales y rocas donde no hay casas
	for i in 220:
		var p := Vector2(_rng.randf_range(area.position.x + 6, area.end.x - 6), _rng.randf_range(area.position.y + 6, area.end.y - 6))
		if not _free_ground(p, 2.5) or p.distance_to(peak) < 20.0:
			continue
		if not planner.fits(LotPlanner.rect_polygon(p, Vector2(3, 3), 0.0), 2.5, 2.0):
			continue
		var roll := _rng.randf()
		if roll < 0.45:
			_prop(TREES[_rng.randi() % TREES.size()], p, _rng.randf() * TAU, _rng.randf_range(0.75, 1.1))
		elif roll < 0.7:
			_prop("nopal_alto" if _rng.randf() < 0.5 else "nopal", p, _rng.randf() * TAU, _rng.randf_range(0.8, 1.3))
		elif roll < 0.85:
			_prop(["roca_rock_largeA", "roca_rock_tallE", "roca_stone_largeA"][_rng.randi() % 3], p, _rng.randf() * TAU, _rng.randf_range(0.6, 1.0))
		else:
			_prop(["arbusto", "arbusto_grande", "arbusto_flores"][_rng.randi() % 3], p, _rng.randf() * TAU)
	if _colonial == null:
		_along_streets(area, 18.0, 0.9, func(p: Vector2, yaw: float) -> void:
			_prop("farol_colonial", p, yaw), StreetPlan.CALLE)
	_sign(StreetLayouts.polar(peak, 118, 62), 0.4, "SUBIDA DE LA CRUZ", "395333")


## Escalinata entre dos calles. El relieve debajo ya es una rampa recta
## (CityGrid.flights); los peldaños se apoyan en ella y una rampa invisible
## a media altura de cada peldaño es lo que pisa el jugador.
func _stairs(flight: Array) -> void:
	var from: Vector2 = flight[0]
	var to: Vector2 = flight[1]
	var half: float = flight[2]
	var ends: Vector2 = flight[3]
	if ends.y < ends.x:
		var swap := from
		from = to
		to = swap
		ends = Vector2(ends.y, ends.x)
	var length := from.distance_to(to)
	var along := (to - from) / length
	var climb := ends.y - ends.x
	var count := maxi(1, ceili(climb / 0.17))
	var rise := climb / count
	var tread := length / count
	var yaw := atan2(along.x, along.y)
	var flat := Basis(Vector3.UP, yaw)
	var stone := _g.material(Color("b9a68a"))
	var nose := _g.material(Color("cbb998"))
	for k in count:
		var p := from + along * (k + 0.5) * tread
		var top := ends.x + rise * (k + 1)
		var bottom := ends.x + rise * k - 0.5
		var step := Transform3D(flat, Vector3(p.x, (top + bottom) * 0.5, p.y))
		_g.box(Vector3(half * 2.0, top - bottom, tread + 0.02), step, stone)
		# Canto de cantera más claro al frente de cada peldaño
		_g.box(Vector3(half * 2.0 + 0.02, 0.06, 0.12), Transform3D(flat, Vector3(p.x, top - 0.02, p.y) - Vector3(along.x, 0, along.y) * (tread * 0.5 - 0.06)), nose)
	var pitch := atan2(climb, length)
	var slope := flat * Basis(Vector3.RIGHT, -pitch)
	var middle := from.lerp(to, 0.5)
	var line := Vector3(middle.x, (ends.x + ends.y) * 0.5 + rise * 0.5, middle.y)
	var span := sqrt(length * length + climb * climb)
	_g.collider_box(Vector3(half * 2.0, 0.6, span), Transform3D(slope, line).translated_local(Vector3(0, -0.3, 0)))
	if _colonial == null or not Ensanche.contains(middle):
		muros(flight)


## Los muros de los lados de una escalinata, abiertos donde sale una vereda (`huecos`, puntos en la orilla)
func muros(flight: Array, huecos: Array[Vector2] = []) -> void:
	var from: Vector2 = flight[0]
	var to: Vector2 = flight[1]
	var ends: Vector2 = flight[3]
	var length := from.distance_to(to)
	var along := (to - from) / length
	var wall := _g.material(Color("a2917a"))
	var rail := _g.material(Color("33302c"), 0.4, 0.6)
	var climb := ends.y - ends.x
	var alza := absf(climb) / maxi(1, ceili(absf(climb) / 0.17)) * 0.5
	var slope := Basis(Vector3.UP, atan2(along.x, along.y)) * Basis(Vector3.RIGHT, -atan2(climb, length))
	for sign: float in [-1.0, 1.0]:
		var fuera := Vector2(along.y, -along.x) * sign * (float(flight[2]) + 0.2)
		var cortes := []
		for p in huecos:
			var t := (p - from).dot(along)
			if (p - from).dot(fuera) > 0.0 and t > -1.0 and t < length + 1.0:
				cortes.append(t)
		cortes.sort()
		var tramos := []
		var desde := 0.0
		for t: float in cortes:
			if t - 1.35 > desde + 0.4:
				tramos.append(Vector2(desde, t - 1.35))
			desde = maxf(desde, t + 1.35)
		if desde < length - 0.4:
			tramos.append(Vector2(desde, length))
		for tramo: Vector2 in tramos:
			var medio := (tramo.x + tramo.y) * 0.5
			var p := from + along * medio + fuera
			var line := Transform3D(slope, Vector3(p.x, lerpf(ends.x, ends.y, medio / length) + alza, p.y))
			_g.box(Vector3(0.4, 1.7, (tramo.y - tramo.x) / cos(atan2(climb, length))), line.translated_local(Vector3(0, 0.05, 0)), wall, true)
			var a := from + along * tramo.x + fuera
			var c := from + along * tramo.y + fuera
			var low := Vector3(a.x, lerpf(ends.x, ends.y, tramo.x / length) + 1.0, a.y)
			var high := Vector3(c.x, lerpf(ends.x, ends.y, tramo.y / length) + 1.0, c.y)
			_g.cable(low + Vector3.UP * 0.2, high + Vector3.UP * 0.2, 0.0, 1, rail)
			var posts := maxi(2, ceili((tramo.y - tramo.x) / 3.0) + 1)
			for i in posts:
				_g.box(Vector3(0.06, 0.5, 0.06), Transform3D(Basis.IDENTITY, low.lerp(high, float(i) / (posts - 1))), rail)


## Mirador del Cerro de la Cruz: explanada, pretil, la cruz y bancas mirando a la ciudad
func _mirador(peak: Vector2) -> void:
	var base := _at(peak, 0.0)
	var cantera := _g.material(Color("cdbb9b"))
	# Losa con faldón: si la ladera baja un poco en una orilla no se ve el hueco
	_g.box(Vector3(26, 1.5, 26), base.translated_local(Vector3(0, -0.7, 0)), cantera, true)
	for i in 4:
		var side := base.rotated_local(Vector3.UP, TAU * i / 4.0)
		for k in range(-2, 3):
			if i == 1 and absi(k) < 2:
				continue
			# Donde llega la calle el pretil se abre: ningún bloque sobre el arroyo
			var block := side.translated_local(Vector3(k * 4.0, 0.7, 13.2))
			var reach := block.basis.x * 1.9
			var ends := [block.origin - reach, block.origin, block.origin + reach]
			var on_road := false
			for e: Vector3 in ends:
				if StreetPlan.street_distance(Vector2(e.x, e.z)) < StreetPlan.AVENIDA + 0.3:
					on_road = true
			if on_road:
				continue
			_g.box(Vector3(3.8, 0.9, 0.5), block, _g.material(Color("b9a68a")), true)
	var cross := base.translated_local(Vector3(0, 0, -6))
	_g.box(Vector3(2.4, 1.2, 2.4), cross.translated_local(Vector3(0, 0.8, 0)), cantera, true)
	_g.box(Vector3(0.9, 14.0, 0.9), cross.translated_local(Vector3(0, 8.0, 0)), _g.material(Color("f4efe4")), true)
	_g.box(Vector3(6.2, 0.9, 0.9), cross.translated_local(Vector3(0, 11.2, 0)), _g.material(Color("f4efe4")))
	for i in 6:
		var at := peak + Vector2.from_angle(TAU * i / 6.0 + 0.3) * 10.5
		var facing := at - peak
		var bench := _at(at, 0.4, atan2(facing.x, facing.y) + PI)
		_box(Vector3(2.2, 0.12, 0.6), bench.translated_local(Vector3(0, 0.48, 0)), "8c5a36", true)
	for i in 4:
		_prop("farol_colonial", peak + Vector2.from_angle(TAU * i / 4.0 + PI / 4.0) * 13.5)
	_sign(peak + Vector2(0, 13), PI, "MIRADOR DE LA CRUZ", "395333")


# --- Barrio Cobre ----------------------------------------------------------------------------

func _popular() -> void:
	var area: Rect2 = StreetPlan.AREAS[StreetPlan.POPULAR]
	var planner := LotPlanner.new(area, 301)
	var market := StreetLayouts.MARKET
	planner.reserve_circle(market, 25.0)
	if _colonial != null:
		_colonial.popular(planner, area, market)
		_sign(m_letrero(market), PI * 0.25, "MERCADO DEL MINERO", "4a3a30")
		return
	# El tianguis ocupa las banquetas de su calle
	var tianguis_area := Rect2(-210, 180, 110, 40)
	var homes := ["popular_a", "popular_b", "popular_c", "popular_d", "popular_e", "popular_f", "popular_g",
		"popular_h", "popular_i", "taller_a", "taller_b", "loma_b", "loma_d", "loma_h", "loma_n"]
	# Unos cuantos edificios de departamentos sobre la calzada; lo demás son casas
	var blocks := [0]
	planner.fill_frontage(["bloque_a", "bloque_b"], _kit_size, func(id: String, p: Vector2, yaw: float, size: Vector2) -> void:
		if blocks[0] < 6 and _rng.randf() < 0.35:
			blocks[0] += 1
			_house(id, p, yaw, size, Color(0, 0, 0)), 26.0, 0.6, StreetPlan.AVENIDA, StreetPlan.AVENIDA)
	var build_home := func(id: String, p: Vector2, yaw: float, size: Vector2) -> void:
		_house(_varied(id, homes, p, size), p, yaw, size, _paint(POPULAR), Color("8a7b6a"))
	planner.fill_frontage(homes, _kit_size, func(id: String, p: Vector2, yaw: float, size: Vector2) -> void:
		_house(_varied(id, homes, p, size), p, yaw, size, _paint(POPULAR), Color("8a7b6a"))
		if _rng.randf() < 0.25:
			_prop("contenedor_basura" if _rng.randf() < 0.5 else "caja_carton", p + Vector2(sin(yaw), cos(yaw)) * (size.y * 0.5 + 1.3), yaw), 0.2, 2.8)
	planner.fill_interior(["popular_a", "popular_b", "popular_d", "popular_e", "popular_h", "loma_b", "loma_c", "loma_n"], _kit_size, build_home, 6.0)
	_scatter(planner, area, 140, ["tabachin_3", "fresno_4", "nopal_alto", "arbusto_grande", "contenedor_basura", "caja_carton", "lena"])
	_mercado(market)
	# Puestos a los dos lados de la Calle del Tianguis
	var colors := ["puesto_rosa", "puesto_azul", "puesto_naranja", "puesto_verde"]
	# Los puestos van en la banqueta: en los cruces la otra calle quedaría debajo
	_along_streets(tianguis_area, 4.2, 1.6, func(p: Vector2, yaw: float) -> void:
		if StreetPlan.street_distance(p) >= StreetPlan.AVENIDA + 1.5:
			_prop(colors[_rng.randi() % colors.size()], p, yaw + PI * 0.5, 1.0, true), 0.0)
	_sign(Vector2(-136, 222), 0.0, "TIANGUIS DEL COBRE", "87253d")
	for i in 60:
		var p := Vector2(_rng.randf_range(area.position.x + 8, area.end.x - 8), _rng.randf_range(area.position.y + 8, area.end.y - 8))
		if _free_ground(p, 2.0) and planner.fits(LotPlanner.rect_polygon(p, Vector2(4, 4), 0.0), 2.0, 2.0):
			_prop(["tabachin_4", "fresno_5", "nopal_alto", "arbusto"][_rng.randi() % 4], p, _rng.randf() * TAU)


func m_letrero(market: Vector2) -> Vector2:
	return market + Vector2(-20, -18)


## Plaza del mercado: lonas en hileras, la fuente al centro y carretas de frutas
func _mercado(m: Vector2) -> void:
	_prop("fuente_redonda", m, 0.0, 0.9, true)
	var colors := ["puesto_rosa", "puesto_azul", "puesto_naranja", "puesto_verde"]
	for row in [-12.0, -6.0, 6.0, 12.0]:
		for col in range(-5, 6):
			if absf(row) < 8.0 and absi(col) < 2:
				continue
			# La lona del puesto sobresale casi 2 m: junto a la calle se queda fuera la hilera
			var spot := m + Vector2(col * 3.0, row)
			if StreetPlan.street_distance(spot) < StreetPlan.AVENIDA + 2.5:
				continue
			_prop(colors[posmod(col + int(row), 4)], spot, 0.0 if row < 0 else PI, 1.0, true)
	for p: Vector2 in [m + Vector2(-16, 0), m + Vector2(16, 0), m + Vector2(0, -16), m + Vector2(0, 16)]:
		# Una carreta junto al arroyo sacaba la lanza a la calle
		if StreetPlan.street_distance(p) >= StreetPlan.AVENIDA + 2.5:
			_prop("carreta", p, _rng.randf() * TAU, 1.0, true)
	_sign(m + Vector2(-20, -18), PI * 0.25, "MERCADO DEL MINERO", "87253d")


# --- Zona Fabril -----------------------------------------------------------------------------

func _fabril() -> void:
	var area: Rect2 = StreetPlan.AREAS[StreetPlan.FABRIL]
	var planner := LotPlanner.new(area, 401)
	planner.claim(LotPlanner.rect_polygon(StreetLayouts.REFINERY, Vector2(68, 36), 0.0))
	for i in 30:
		planner.reserve_circle(StreetLayouts.dren_axis(Vector2(lerpf(110, 420, i / 29.0), -290)), StreetLayouts.DREN_TOP + 4.0)
	_dren()
	_dren_obras(planner)
	for deck: Array in StreetPlan.decks:
		# Los tramos con nivel propio son del Puente del Estrecho, que se arma en isla_mundo.gd
		if deck.size() <= 3:
			_bridge(deck[0], deck[1], deck[2])
	# Naves y talleres del catálogo; en las avenidas, bodegas largas
	var warehouses := ["nave_a", "nave_b", "nave_c", "nave_d", "nave_e", "nave_f", "nave_g", "nave_h", "nave_i", "nave_j",
		"nave_k", "nave_l", "nave_m", "nave_n", "galpao", "galpao_chapa", "oficina"]
	var usable: Array = []
	for model: String in warehouses:
		if _buildings.has_model(model):
			usable.append(model)
	var names := ["ACEROS DEL DREN", "FUNDIDORA COBRE", "TRANSPORTES", "BODEGA 12", "REFACCIONARIA", "EMPACADORA", "LÁMINAS"]
	planner.fill_frontage(usable, func(id: String) -> Vector2: return _buildings.footprint(id, 9.0),
		func(id: String, p: Vector2, yaw: float, _size: Vector2) -> void:
			_buildings.place_lot(id, p, yaw, 9.0, names[_rng.randi() % names.size()] if _rng.randf() < 0.3 else ""), 4.0, 1.5)
	# Chimeneas, tanques y la torre de agua de la fundidora
	for p: Vector2 in [Vector2(150, -400), Vector2(398, -330), Vector2(250, -400), Vector2(386, -180)]:
		if planner.fits(LotPlanner.rect_polygon(p, Vector2(8, 8), 0.0), 2.0, 2.0):
			var base := _at(p)
			for i in 5:
				_g.cyl(2.2 - i * 0.2, 2.4 - i * 0.2, 6.0, base.translated_local(Vector3(0, 3.0 + 6.0 * i, 0)), _g.material(Color("b9472f" if i % 2 == 0 else "e2d7b5")), 12, true)
			planner.claim(LotPlanner.rect_polygon(p, Vector2(8, 8), 0.0))
	for p: Vector2 in [Vector2(176, -330), Vector2(340, -330), Vector2(240, -250), Vector2(360, -250)]:
		if planner.fits(LotPlanner.rect_polygon(p, Vector2(10, 10), 0.0), 2.0, 2.0):
			_prop("tinaco_torre", p, 0.0, 1.6, true)
			planner.claim(LotPlanner.rect_polygon(p, Vector2(10, 10), 0.0))
	for i in 40:
		var p := Vector2(_rng.randf_range(area.position.x + 8, area.end.x - 8), _rng.randf_range(area.position.y + 8, area.end.y - 8))
		if StreetLayouts.dren_depth(p) > 0.0 or not _free_ground(p, 1.5):
			continue
		if planner.fits(LotPlanner.rect_polygon(p, Vector2(13, 4.5), 0.0), 1.5, 3.0):
			_container_stack(p, _rng.randi_range(1, 3))
			planner.claim(LotPlanner.rect_polygon(p, Vector2(13, 4.5), 0.0))
	_along_streets(area, 22.0, 1.0, func(p: Vector2, yaw: float) -> void:
		_prop("luminaria", p, yaw + PI), StreetPlan.CALLE)
	_sign(Vector2(124, -308), PI * 0.5, "DREN DEL COBRE", "283746")
	if _colonial != null:
		_colonial.fabril(area, planner)


func _container_stack(p: Vector2, count: int) -> void:
	var paints := ["a6402c", "dc912d", "25576a", "288885", "d6ceac"]
	var base := _at(p)
	for i in count:
		var paint: String = paints[_rng.randi() % paints.size()]
		_box(Vector3(11.7, 2.9, 3.6), base.translated_local(Vector3(0, 1.45 + 2.9 * i, 0)), paint, true)
		for rib in range(-5, 6):
			_box(Vector3(0.1, 2.7, 3.7), base.translated_local(Vector3(rib, 1.45 + 2.9 * i, 0)), paint)


## Dren de concreto: barandales arriba. El agua del fondo la pinta surface.gdshader
func _dren() -> void:
	var rail := _g.material(Color("9ea3a3"), 0.4, 0.5)
	var path: Array = StreetLayouts.DREN
	for i in range(1, path.size()):
		var a: Vector2 = path[i - 1]
		var b: Vector2 = path[i]
		var length := a.distance_to(b)
		var along := (b - a) / length
		var normal := Vector2(-along.y, along.x)
		var yaw := atan2(along.x, along.y)
		var t := 0.0
		while t < length:
			var p := a + along * t
			var depth := StreetLayouts.dren_depth(p)
			if depth > 2.0 and fmod(t, 4.0) < 2.0:
				for side: float in [-1.0, 1.0]:
					var top := p + normal * side * (StreetLayouts.DREN_TOP + 0.8)
					# El tramo mide 4 m: si su otra punta llega al puente, se metía a la calle de arriba
					var reach := top + along * 4.0
					if CityGrid.deck_y(top.x, top.y) > -INF or CityGrid.deck_y(reach.x, reach.y) > -INF or StreetPlan.street_distance(reach) < StreetPlan.AVENIDA + 0.5:
						continue
					var ty := CityGrid.ground_y(top.x, top.y)
					var post := Transform3D(Basis(Vector3.UP, yaw), Vector3(top.x, ty, top.y))
					_g.box(Vector3(0.08, 1.1, 0.08), post.translated_local(Vector3(0, 0.55, 0)), rail)
					_g.box(Vector3(0.06, 0.06, 4.0), post.translated_local(Vector3(0, 1.05, 2.0)), rail)
					_g.box(Vector3(0.06, 0.06, 4.0), post.translated_local(Vector3(0, 0.6, 2.0)), rail)
			t += 2.0


## Boca de drenaje en el talud: muro de cabeza, aletas, tubos con reja y el escurrimiento al centro
func _boca(x: float, side: float, tubos: int, radio: float, rotulo := "") -> void:
	var axis := StreetLayouts.dren_axis(Vector2(x, -290))
	var suelo := CityGrid.ground_y(axis.x, axis.y)
	var concrete := _g.material(Color("a39e92"))
	var remate := _g.material(Color("bdb7a9"))
	var hueco := _g.material(Color("0d1112"))
	var fierro := _g.material(Color("5b4a3c"), 0.4, 0.4)
	var agua := _g.material(Color("22312f"), 0.1, 0.3)
	# Eje local: +Z sale del talud hacia el centro del dren
	var base := Transform3D(Basis(Vector3.UP, PI if side > 0.0 else 0.0), Vector3(axis.x, suelo, axis.y + side * 9.2))
	var ancho := tubos * radio * 2.0 + (tubos + 1) * 0.8
	var alto := radio * 2.0 + 1.5
	_g.box(Vector3(ancho, alto, 5.5), base.translated_local(Vector3(0, alto * 0.5 - 0.1, -2.75)), concrete, true)
	_g.box(Vector3(ancho + 0.6, 0.35, 5.9), base.translated_local(Vector3(0, alto + 0.05, -2.75)), remate, true)
	for lado: float in [-1.0, 1.0]:
		_g.box(Vector3(0.5, alto * 0.62, 2.6), base.translated_local(Vector3(lado * (ancho * 0.5 + 0.25), alto * 0.31 - 0.1, -0.2)), concrete, true)
	var acostado := Basis(Vector3.RIGHT, PI * 0.5)
	for i in tubos:
		var cx := (i - (tubos - 1) * 0.5) * (radio * 2.0 + 0.8)
		var centro := base.translated_local(Vector3(cx, radio + 0.45, 0.0))
		_g.cyl(radio, radio, 0.08, centro * Transform3D(acostado, Vector3.ZERO), hueco, 24)
		_g.torus(radio, radio + 0.24, centro * Transform3D(acostado, Vector3(0, 0, 0.05)), remate, 24)
		for b in range(-3, 4):
			var bx := b * radio / 3.6
			var h := sqrt(maxf(0.0, radio * radio - bx * bx)) * 2.0
			_g.box(Vector3(0.06, h, 0.06), centro.translated_local(Vector3(bx, 0, 0.12)), fierro)
		_g.box(Vector3(radio * 0.7, 0.02, 8.2), base.translated_local(Vector3(cx, 0.05, 4.1)), agua)
		_g.box(Vector3(radio * 0.7, 0.5, 0.03), base.translated_local(Vector3(cx, 0.22, 0.1)), agua)
	if rotulo != "":
		_g.text(rotulo, 0.62, 0.03, base.translated_local(Vector3(0, alto - 0.42, 0.03)), _g.material(Color("2f4f57")))


## De dónde llega y a dónde se va el agua del dren
func _dren_obras(planner: LotPlanner) -> void:
	_boca(172.0, -1.0, 3, 1.35, "COLECTOR LA LOMA")
	_boca(240.0, 1.0, 1, 1.0, "D-7")
	_boca(286.0, -1.0, 1, 1.0, "D-8")
	_boca(342.0, 1.0, 2, 1.0, "D-9")
	# Cárcamo: levanta el agua con bombas y la manda a la playa por dos tubos
	var sitio := Vector2(372, -322)
	planner.claim(LotPlanner.rect_polygon(sitio, Vector2(20, 14), 0.0))
	var base := _at(sitio)
	var muro := _g.material(Color("c9c0ab"))
	var franja := _g.material(Color("2f6f73"))
	var tubo := _g.material(Color("2f7f86"), 0.4, 0.4)
	_g.box(Vector3(15, 5.4, 9), base.translated_local(Vector3(0, 2.7, 0)), muro, true)
	_g.box(Vector3(15.1, 0.9, 9.1), base.translated_local(Vector3(0, 0.45, 0)), franja)
	_g.box(Vector3(15.8, 0.4, 9.8), base.translated_local(Vector3(0, 5.6, 0)), _g.material(Color("6f7472")), true)
	for i in 5:
		_g.box(Vector3(1.7, 1.3, 0.1), base.translated_local(Vector3(-5.6 + i * 2.8, 3.5, 4.52)), _g.material(Color("26363a"), 0.2, 0.4))
	_g.text("CÁRCAMO DE BOMBEO 3", 0.8, 0.04, base.translated_local(Vector3(0, 4.75, 4.54)), franja)
	for i in 2:
		var x := -3.0 + i * 6.0
		var a := base * Vector3(x, 1.4, 4.4)
		var b := base * Vector3(x, 1.4, 15.0)
		var c := Vector3(b.x, -5.6, b.z + 8.0)
		_g.cyl(0.55, 0.55, a.distance_to(b), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), (a + b) * 0.5), tubo, 16, true)
		var baja := c - b
		_g.cyl(0.55, 0.55, baja.length(), Transform3D(Basis(Quaternion(Vector3.UP, baja.normalized())), (b + c) * 0.5), tubo, 16)
		_g.sphere(0.62, Transform3D(Basis.IDENTITY, b), tubo, 12)
		_g.box(Vector3(1.5, 1.4, 0.5), Transform3D(Basis.IDENTITY, Vector3(b.x, 0.7, b.z - 2.0)), muro, true)


## Puente de concreto sobre el dren: losa, pretiles y dos pilas fuera de la calzada de abajo
func _bridge(a: Vector2, b: Vector2, half: float) -> void:
	var length := a.distance_to(b)
	var along := (b - a) / length
	var ya := CityGrid.deck_y(a.x, a.y)
	var yb := CityGrid.deck_y(b.x, b.y)
	var mid := (a + b) * 0.5
	var pitch := atan2(yb - ya, length)
	var basis := Basis(Vector3.UP, atan2(along.x, along.y)) * Basis(Vector3.RIGHT, -pitch)
	var top := Transform3D(basis, Vector3(mid.x, (ya + yb) * 0.5 + CityTerrain.COLLISION_LIFT, mid.y))
	var concrete := _g.material(Color("b7b3a8"))
	var slab := Vector3(half * 2.0, 0.9, length + 1.0)
	_g.box(slab, top.translated_local(Vector3(0, -0.45, 0)), concrete, true)
	# Asfalto sobre la losa con su raya central
	_g.box(Vector3(half * 2.0 - 2.4, 0.03, length + 1.0), top.translated_local(Vector3(0, 0.015, 0)), _g.material(Color("3a4549")))
	_g.box(Vector3(0.18, 0.035, length + 1.0), top.translated_local(Vector3(0, 0.02, 0)), _g.material(Color("e6c786")))
	for side: float in [-1.0, 1.0]:
		_g.box(Vector3(0.45, 1.0, length + 1.0), top.translated_local(Vector3(side * (half - 0.22), 0.5, 0)), concrete, true)
		_g.box(Vector3(1.2, 0.12, length + 1.0), top.translated_local(Vector3(side * (half - 1.2), 0.12, 0)), _g.material(Color("cfc8b8")), true)
	# Pilas que bajan al fondo a los lados del canalito
	var axis := StreetLayouts.dren_axis(mid)
	for offset: float in [-StreetLayouts.DREN_FLOOR + 1.0, StreetLayouts.DREN_FLOOR - 1.0]:
		var foot := axis + along * offset
		var floor_y := CityGrid.ground_y(foot.x, foot.y)
		var height := (ya + yb) * 0.5 - 0.9 - floor_y
		if height > 0.5:
			_g.box(Vector3(half * 1.4, height, 1.2), Transform3D(Basis(Vector3.UP, atan2(along.x, along.y)), Vector3(foot.x, floor_y + height * 0.5, foot.y)), concrete, true)


# --- Lomas del Mar ---------------------------------------------------------------------------

func _lomas() -> void:
	var area: Rect2 = StreetPlan.AREAS[StreetPlan.LOMAS]
	var planner := LotPlanner.new(area, 501)
	var point := StreetLayouts.POINT
	planner.reserve_circle(point, 20.0)
	var villas: Array = []
	for model in ["villa_a", "villa_b", "villa_c", "villa_d", "villa_e", "villa_f", "villa_g", "villa_h",
			"villa_i", "villa_j", "villa_k", "villa_l", "villa_m", "villa_n", "villa_o", "villa_p", "villa_q",
			"villa_r", "villa_s", "villa_t", "casa_alto_padrao", "casa_medio_alta"]:
		if _buildings.has_model(model):
			villas.append(model)
	planner.fill_frontage(villas, func(id: String) -> Vector2: return _buildings.footprint(id, _villa_scale(id)) + Vector2(10, 12),
		func(id: String, p: Vector2, yaw: float, size: Vector2) -> void:
			_mansion(id, p, yaw, size), 4.0, 0.5)
	# Mirador del Faro con la torre vieja y sus cañones
	var tower := _at(point, 0.0)
	_g.box(Vector3(18, 1.5, 18), tower.translated_local(Vector3(0, -0.7, 0)), _g.material(Color("cdbb9b")), true)
	_kits.add("torre_vigia", tower.translated_local(Vector3(0, 0.05, 0)), Color(0, 0, 0), true)
	for i in 4:
		var at := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 4.0 + PI / 4.0) * 9.0
		_kits.add("canon_grande", tower.translated_local(at + Vector3(0, 0.05, 0)).rotated_local(Vector3.UP, TAU * i / 4.0 + PI / 4.0 + PI), Color(0, 0, 0), true)
	_sign(point + Vector2(-9.5, 0), -PI * 0.5, "MIRADOR DEL FARO", "1f5a57")
	# Palmeras y rocas por la costera
	_along_streets(area, 12.0, 1.4, func(p: Vector2, _yaw: float) -> void:
		_palm(p), StreetPlan.CALLE)
	for i in 40:
		var p := Vector2(_rng.randf_range(392, 412), _rng.randf_range(170, 410))
		if _free_ground(p, 2.0) and StreetPlan.street_distance(p) > StreetPlan.AVENIDA + 2.0:
			_prop("roca_costa" if _rng.randf() < 0.3 else "roca_rock_largeC", p, _rng.randf() * TAU, _rng.randf_range(0.5, 0.9))
	# Los retornos van sin fuente: quedaba encima del asfalto, en medio del arroyo
	if _colonial != null:
		_colonial.lomas(area)



func _villa_scale(id: String) -> float:
	return 11.0 if id.begins_with("villa_") else 9.0


## Mansión con jardín, alberca detrás de la casa y seto alrededor del lote
func _mansion(id: String, center: Vector2, yaw: float, lot: Vector2) -> void:
	var meters := _villa_scale(id)
	var house := _buildings.footprint(id, meters)
	var front := Vector2(sin(yaw), cos(yaw))
	var right := Vector2(cos(yaw), -sin(yaw))
	var at := center + front * (lot.y * 0.5 - house.y * 0.5 - 3.0)
	_buildings.place_lot(id, at, yaw, meters)
	var pool_at := center - front * (lot.y * 0.5 - 4.5) + right * (lot.x * 0.15)
	var heights := _bounds(pool_at, Vector2(9, 5), yaw)
	var pool := Transform3D(Basis(Vector3.UP, yaw), Vector3(pool_at.x, heights.y + 0.05, pool_at.y))
	if _colonial != null and absf(heights.y - CityGrid.ground_y(at.x, at.y)) > 2.2:
		# En la ladera la alberca quedaba a la altura del techo
		return
	_g.box(Vector3(9.6, 0.5, 5.6), pool.translated_local(Vector3(0, -0.05, 0)), _g.material(Color("eeeae0")), true)
	_g.box(Vector3(8.4, 0.08, 4.4), pool.translated_local(Vector3(0, 0.22, 0)), _g.material(Color("3fb7d8"), 0.2, 0.1))
	if heights.y - heights.x > 0.1:
		_g.box(Vector3(9.6, heights.y - heights.x + 0.4, 5.6), pool.translated_local(Vector3(0, -(heights.y - heights.x + 0.4) * 0.5 - 0.2, 0)), _g.material(Color("a59379")), true)
	# Camastros junto a la alberca
	for k in 2:
		var chair := pool.translated_local(Vector3(-2.5 + k * 1.6, 0.25, -3.6))
		_g.box(Vector3(0.8, 0.12, 2.0), chair, _g.material(Color("f2f2ee")))
	# Seto a los lados y atrás, y árboles en el jardín
	for side: float in [-1.0, 1.0]:
		var edge := center + right * side * (lot.x * 0.5 - 0.6)
		for k in range(-2, 3):
			var hedge_at := edge + front * k * lot.y * 0.2
			if _free_ground(hedge_at, 1.0):
				_prop("seto", hedge_at, yaw, 1.0)
	for k in range(-2, 3):
		var back := center - front * (lot.y * 0.5 - 0.6) + right * k * lot.x * 0.2
		if _free_ground(back, 1.0):
			_prop("seto", back, yaw + PI * 0.5, 1.0)
	_palm(center - front * (lot.y * 0.5 - 2.0) - right * (lot.x * 0.5 - 2.5))
	_prop(["tabachin_5", "fresno_4", "tabachin_2"][_rng.randi() % 3], center + front * (lot.y * 0.5 - 2.0) - right * (lot.x * 0.5 - 2.5), _rng.randf() * TAU)


func _palm(p: Vector2) -> void:
	if _free_ground(p, 1.0):
		_palms.append(Vector3(p.x, 0.04, p.y))


# --- Malecón -------------------------------------------------------------------------------

## Galeón restaurante en la marina y lanchas amarradas a los muelles
func _malecon() -> void:
	if _colonial != null:
		_colonial.bahia()
	var lagoon := Vector2(365, 11)
	# La boca del canal queda libre: el galeón se amarra al poniente
	var abierta := Costa.activa()
	var water_y := Isla.SEA_Y if abierta else CityGrid.ground_y(lagoon.x, lagoon.y) + 0.105
	var ship := Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3.ONE * 0.85), Vector3(lagoon.x + (-18.0 if abierta else 23.0), water_y - 1.6, lagoon.y + (8.0 if abierta else 12.0)))
	_kits.add("galeon", ship)
	_kits.collider(Vector3(8.5, 6.0, 24.0), Transform3D(Basis(Vector3.UP, PI * 0.5), ship.origin + Vector3(0, 3.0, 0)))
	var boats := ["barco_008", "barco_010", "barco_015", "barco_018", "barco_022", "barco_028", "barco_012", "barco_020"]
	for i in 3:
		for j in 3:
			var at := Vector3(lagoon.x - 23 + i * 22 - 3.2, water_y - 0.35, lagoon.y - 32 + j * 9.4)
			if i == 2 and j > 0:
				continue
			_kits.add(boats[(i * 3 + j) % boats.size()], Transform3D(Basis(Vector3.UP, PI * (0.5 if j % 2 else -0.5) + _rng.randf_range(-0.1, 0.1)), at))
	_kits.add("barco_005", Transform3D(Basis(Vector3.UP, 0.3), Vector3(lagoon.x + (9.0 if abierta else -8.0), water_y - 0.6, lagoon.y + (2.0 if abierta else 5.0))))
	# Sombrillas de los restaurantes del paseo
	for z in range(-110, 130, 26):
		var p := Vector2(326, z)
		if _free_ground(p, 2.0):
			_umbrella(p, ["e07b2e", "2f79b8", "d6517f"][absi(z) % 3])


func _umbrella(p: Vector2, color: String) -> void:
	var base := _at(p)
	_g.cyl(0.05, 0.05, 2.6, base.translated_local(Vector3(0, 1.3, 0)), _g.material(Color("eeeeee")), 6)
	_g.cyl(0.05, 1.6, 0.6, base.translated_local(Vector3(0, 2.6, 0)), _g.material(Color(color)), 8)
	_g.cyl(0.7, 0.7, 0.72, base.translated_local(Vector3(0, 0.36, 0)), _g.material(Color("f3eee2")), 10, true)
