class_name ColonialMundo
extends Node3D

## Pone la ciudad colonial de la isla grande: las manzanas de la cuadrícula, las fachadas corridas de los
## barrios con trazo propio, sus bardas, banquetas, escalones y farolas. Los edificios vienen de
## Colonial (tools/build_colonial.py); lo que depende de la calle se arma aquí con ColonialObra.
## neighborhoods.gd, barrios_nuevos.gd, district_scene.gd e iconic_places.gd llaman a este nodo.

const ANCHO := 2.3  # banqueta de los barrios
const ALTO := 0.15
const SECTOR := 52.0
const SECTOR_SUELO := 78.0
const PALETA := {
	"CENTRO": "centro", "CENTRO HISTÓRICO": "centro", "GLORIETA DEL SOL": "centro", "LA LOMA": "loma", "LAS CURVAS": "loma",
	"LOMAS DEL MAR": "malecon", "EL MALECÓN": "malecon", "BAHÍA ESMERALDA": "malecon", "ESTADIO COBRE": "barrio", "BARRIO COBRE": "barrio",
	"LA ADUANA": "aduana", "PATIOS DE ADUANA": "aduana", "ZONA FABRIL": "aduana",
}

static var actual: ColonialMundo
static var _calles := []

var _rng := RandomNumberGenerator.new()
var _puestos := {}  # modelo -> Array[Vector2]
var _lejos: Array[GeometryInstance3D] = []
var _cuerpos := {}
var _obras := {}
var _sueltos := {}
var _suelo: ShaderMaterial


func _init() -> void:
	actual = self
	name = "Colonial"
	add_to_group("city_buildings")
	_rng.seed = Ajustes.entero("mapa", "semilla") * 97 + 11


## Misma distancia de dibujo que los demás edificios; el perfil Rendimiento la acorta
func refresh_draw_distance() -> void:
	var distance := maxf(0.0, Ajustes.num("mapa", "distancia_dibujo"))
	if Ajustes.profile == Ajustes.Profile.PERFORMANCE:
		distance = minf(distance, 145.0) if distance > 0.0 else 145.0
	for item in _lejos:
		item.visibility_range_end = maxf(distance - 9.0, 141.0) if distance > 0.0 else 0.0


# --- Edificios --------------------------------------------------------------------------------

func _cuerpo(p: Vector2) -> StaticBody3D:
	var key := Vector2i((p / SECTOR).floor())
	if not _cuerpos.has(key):
		var body := StaticBody3D.new()
		add_child(body)
		_cuerpos[key] = body
	return _cuerpos[key]


func _chocar(shape: Shape3D, xform: Transform3D) -> void:
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = xform
	_cuerpo(Vector2(xform.origin.x, xform.origin.z)).add_child(node)


func obra(p: Vector2) -> ColonialObra:
	var key := Vector2i((p / SECTOR).floor())
	if not _obras.has(key):
		_obras[key] = ColonialObra.new()
	return _obras[key]


## Color del lote: el más distinto de los vecinos dentro de la paleta de la zona
func _pintura(paleta: String) -> Color:
	var tones: Array = Colonial.CALES[paleta]
	return Color(tones[_rng.randi() % tones.size()])


## Pone un edificio con el frente (+Z local) hacia `yaw`. Se asienta casi en el punto más alto de su frente
## y cada puerta que queda en alto recibe sus escalones de cantera.
func edificio(id: String, center: Vector2, yaw: float, paleta: String, banqueta := ALTO, plano := false) -> void:
	var size := Colonial.planta(id)
	var right := Vector2(cos(yaw), -sin(yaw))
	var front := Vector2(sin(yaw), cos(yaw))
	var high := -INF
	var low := INF
	for k in 7:
		var p := center + right * size.x * (k / 6.0 - 0.5) + front * size.y * 0.5
		var h := CityGrid.ground_y(p.x, p.y)
		high = maxf(high, h)
		low = minf(low, h)
	# Los lugares del mapa tienen explanada propia: mandan su nivel, no la calle que sube al lado
	var base := (CityGrid.ground_y(center.x, center.y) if plano else maxf(low, high - 0.22)) + banqueta + 0.03
	# El cimiento del modelo baja 3 m; en una ladera más empinada va sobre un terraplén de mampostería
	var fondo := _fondo(center, size, yaw)
	if base - fondo.x > 2.9:
		var tall := base - fondo.x + 0.4
		var pad := Transform3D(Basis(Vector3.UP, yaw), Vector3(center.x, base - 0.05 - tall * 0.5, center.y))
		obra(center).caja(Vector3(size.x + 0.12, tall, size.y + 0.12), pad, "mamposteria", fondo.x)
		var shape := BoxShape3D.new()
		shape.size = Vector3(size.x, tall, size.y)
		_chocar(shape, pad)
	var xform := Transform3D(Basis(Vector3.UP, yaw), Vector3(center.x, base, center.y))
	_lejos.append(Colonial.poner(self, id, xform, _pintura(paleta), _rng.randf()))
	_chocar(Colonial.forma(id), xform)
	if not _puestos.has(id):
		_puestos[id] = []
	(_puestos[id] as Array).append(center)
	var ficha: Dictionary = Colonial.ficha()[id]
	var hide: Array = ficha.oclusor
	if hide.size() == 6:
		# En Blender (x, y, z); en Godot (x, z, -y)
		var occluder := OccluderInstance3D.new()
		var box := BoxOccluder3D.new()
		box.size = Vector3(hide[3] - hide[0], hide[5] - hide[2], hide[4] - hide[1])
		occluder.occluder = box
		occluder.transform = xform.translated_local(Vector3((hide[0] + hide[3]) * 0.5, (hide[2] + hide[5]) * 0.5, -(hide[1] + hide[4]) * 0.5))
		add_child(occluder)
	for door: Array in ficha.puertas:
		var at := xform * Vector3(door[0], 0.0, -float(door[1]))
		var out := (xform.basis * Vector3(door[2], 0.0, -float(door[3]))).normalized()
		_escalones(at, out, float(door[4]), banqueta)


## Nivel más bajo y más alto del suelo bajo una planta
static func _fondo(center: Vector2, size: Vector2, yaw: float) -> Vector2:
	var result := Vector2(INF, -INF)
	for sx: float in [-0.5, 0.0, 0.5]:
		for sz: float in [-0.5, 0.0, 0.5]:
			var p := center + Vector2(cos(yaw), -sin(yaw)) * sx * size.x + Vector2(sin(yaw), cos(yaw)) * sz * size.y
			var h := CityGrid.ground_y(p.x, p.y)
			result.x = minf(result.x, h)
			result.y = maxf(result.y, h)
	return result


## En una ladera la casa cabe si el cerro no la tapa por atrás ni la deja sobre un muro enorme
static func asienta(id: String, center: Vector2, yaw: float) -> bool:
	var size := Colonial.planta(id)
	var face := center + Vector2(sin(yaw), cos(yaw)) * size.y * 0.5
	var level := CityGrid.ground_y(face.x, face.y)
	var bounds := _fondo(center, size, yaw)
	return bounds.y - level < minf(3.4, float(Colonial.ficha()[id].alto) * 0.45) and level - bounds.x < 3.6


func _escalones(at: Vector3, out: Vector3, width: float, banqueta: float) -> void:
	var foot := at + out * 0.7
	var gap := at.y - CityGrid.ground_y(foot.x, foot.z) - banqueta
	if gap < 0.2:
		return
	var count := clampi(ceili(gap / 0.19), 1, 7)
	var rise := gap / count
	var turn := Basis(Vector3.UP, atan2(out.x, out.z))
	var work := obra(Vector2(at.x, at.z))
	for k in count:
		# El de arriba es el más corto; todos llegan hasta el suelo
		var depth := 0.32 + 0.27 * k
		var top := at.y - rise * k - 0.02
		work.caja(Vector3(width + 0.3 + 0.12 * k, top - at.y + gap + 0.5, depth), Transform3D(turn, Vector3(at.x, (top + at.y - gap - 0.5) * 0.5, at.z) + out * depth * 0.5), "cantera", at.y - gap)


## Elige del grupo el modelo más alejado de sus copias anteriores
func elegir(pool: Array, p: Vector2, evitar: Array = []) -> String:
	var choice := ""
	var best := -INF
	for id: String in pool:
		var gap := 170.0
		for before: Vector2 in _puestos.get(id, []):
			gap = minf(gap, p.distance_to(before))
		var score := gap + _rng.randf_range(0.0, 26.0) - (400.0 if id in evitar else 0.0)
		if score > best:
			best = score
			choice = id
	return choice


# --- Manzanas de la cuadrícula ------------------------------------------------------------------

## Cuatro edificios de esquina en rehilete: cada uno da frente a una calle y remata en la esquina,
## así los cuatro lados quedan cerrados y en medio se abre un patio
func manzana(center: Vector2) -> void:
	var area := CityGrid.district(Vector3(center.x, 0.0, center.y))
	var paleta: String = PALETA.get(area, "centro")
	var pool := Colonial.con_uso(["esquina", paleta])
	var used := []
	for k in 4:
		var yaw := k * PI * 0.5
		var offset := Vector3(-5.7, 0.0, 9.0).rotated(Vector3.UP, yaw)
		var at := center + Vector2(offset.x, offset.z)
		var id := elegir(pool, at, used)
		used.append(id)
		edificio(id, at, yaw, paleta, CityGrid.SIDEWALK_Y)


# --- Barrios con trazo propio ------------------------------------------------------------------

## Fachadas corridas a los dos lados de cada calle, pegadas una a otra
func frentes(planner: LotPlanner, pool: Array, paleta: String, min_half := 0.0, max_half := 99.0, hueco := 0.0) -> int:
	var sizes := {}
	var narrow := 99.0
	for id: String in pool:
		sizes[id] = Colonial.planta(id)
		narrow = minf(narrow, sizes[id].x)
	var placed := 0
	for index in StreetPlan.segments.size():
		var half := StreetPlan.half_widths[index]
		if StreetPlan.flags[index] & (StreetPlan.DECK | StreetPlan.SUNKEN) or half < min_half or half > max_half:
			continue
		var edge := StreetPlan.segments[index]
		var a := Vector2(edge.x, edge.y)
		var b := Vector2(edge.z, edge.w)
		if not planner.area.grow(1.0).has_point(a) or not planner.area.grow(1.0).has_point(b):
			continue
		var length := a.distance_to(b)
		var along := (b - a) / length
		for side: float in [-1.0, 1.0]:
			var normal := Vector2(-along.y, along.x) * side
			var yaw := atan2(-normal.x, -normal.y)
			var t := -1.0
			while t < length - narrow + 1.0:
				var spot := a + along * (t + narrow * 0.5) + normal * (half + ANCHO + 0.6)
				if StreetPlan.street_distance(spot) < StreetPlan.AVENIDA + ANCHO:
					t += 1.2
					continue
				var order := pool.duplicate()
				var first := elegir(pool, spot)
				order.erase(first)
				order.sort_custom(func(m: String, n: String) -> bool: return sizes[m].x > sizes[n].x)
				order.push_front(first)
				var done := false
				var tries := 0
				for id: String in order:
					var size: Vector2 = sizes[id]
					if t + size.x > length + 1.6 or tries >= 5:
						continue
					if id != first and _cerca(id, spot, 30.0) and tries < 3:
						continue
					tries += 1
					var center := a + along * (t + size.x * 0.5) + normal * (half + ANCHO + 0.04 + size.y * 0.5)
					var polygon := LotPlanner.rect_polygon(center, size - Vector2.ONE * 0.1, yaw)
					if asienta(id, center, yaw) and planner.fits(polygon, ANCHO - 0.12, 1.0):
						edificio(id, center, yaw, paleta)
						planner.claim(polygon)
						placed += 1
						t += size.x + 0.03 + (_rng.randf_range(0.0, hueco) if hueco > 0.0 else 0.0)
						done = true
						break
				if not done:
					t += 0.9
	return placed


func _cerca(id: String, p: Vector2, reach: float) -> bool:
	for before: Vector2 in _puestos.get(id, []):
		if before.distance_to(p) < reach:
			return true
	return false


## Casas en el corazón de la manzana, mirando a la calle más cercana
func interiores(planner: LotPlanner, pool: Array, paleta: String, step: float) -> void:
	planner.fill_interior(pool, Colonial.planta, func(id: String, p: Vector2, yaw: float, _size: Vector2) -> void:
		if asienta(id, p, yaw):
			edificio(id, p, yaw, paleta), step)


static func _ocupado(planner: LotPlanner, p: Vector2) -> bool:
	for zone: Array in planner.keep_out:
		if p.distance_to(zone[0]) < float(zone[1]):
			return true
	for polygon: PackedVector2Array in planner._cells.get(Vector2i((p / LotPlanner.CELL).floor()), []):
		if Geometry2D.is_point_in_polygon(p, polygon):
			return true
	return false


## Donde no cupo una casa, una barda sigue la línea de la calle para que la cuadra no quede chimuela
func bardas(planner: LotPlanner, alta := 2.7, mata := 0.4) -> void:
	for index in StreetPlan.segments.size():
		if StreetPlan.flags[index] & (StreetPlan.DECK | StreetPlan.SUNKEN):
			continue
		var edge := StreetPlan.segments[index]
		var a := Vector2(edge.x, edge.y)
		var b := Vector2(edge.z, edge.w)
		if not planner.area.grow(1.0).has_point(a) or not planner.area.grow(1.0).has_point(b):
			continue
		var length := a.distance_to(b)
		var along := (b - a) / length
		var line := StreetPlan.half_widths[index] + ANCHO + 0.25
		for side: float in [-1.0, 1.0]:
			var normal := Vector2(-along.y, along.x) * side
			var from := NAN
			var t := -3.0
			while t <= length + 3.0:
				var p := a + along * t + normal * line
				var free := planner.area.grow(-1.0).has_point(p) and StreetPlan.street_distance(p) > StreetPlan.AVENIDA + ANCHO + 0.18 and not _ocupado(planner, p)
				if free and is_nan(from):
					from = t
				if (not free or t + 0.5 > length + 3.0) and not is_nan(from):
					if t - from > 0.8:
						_barda(a + along * (from - 0.35) + normal * line, a + along * (t - 0.15) + normal * line, normal, alta, mata)
					from = NAN
				t += 0.5


func _barda(a: Vector2, b: Vector2, normal: Vector2, alta: float, mata: float) -> void:
	var length := a.distance_to(b)
	var along := (b - a) / length
	var height := alta + _rng.randf_range(-0.35, 0.45)
	var tone := _rng.randi_range(0, 3)
	var count := maxi(1, roundi(length / 2.6))
	var gate := count / 2 if length > 6.0 and _rng.randf() < 0.55 else -1
	# La fachada de la barda mira a la calle, al revés que `normal`
	var turn := Basis(Vector3.UP, atan2(-normal.x, -normal.y))
	var work := obra((a + b) * 0.5)
	var step := length / count
	for k in count:
		var c := a + along * step * (k + 0.5)
		var g0 := CityGrid.ground_y(c.x - along.x * step * 0.5, c.y - along.y * step * 0.5)
		var g1 := CityGrid.ground_y(c.x + along.x * step * 0.5, c.y + along.y * step * 0.5)
		var ground := minf(g0, g1)
		var top := maxf(g0, g1) + height
		var middle := Vector3(c.x, (ground - 0.6 + top) * 0.5, c.y)
		work.tono = tone
		if k == gate:
			var open := minf(2.3, step - 0.5)
			for s: float in [-1.0, 1.0]:
				work.caja(Vector3((step - open) * 0.5, top - ground + 0.6, 0.36), Transform3D(turn, middle).translated_local(Vector3(s * (step + open) * 0.25, 0, 0)), "muro", ground, 0.2)
				work.caja(Vector3(0.3, top - ground + 0.85, 0.52), Transform3D(turn, middle).translated_local(Vector3(s * (open * 0.5 + 0.12), 0.12, 0)), "cantera", ground)
			work.caja(Vector3(open, top - ground - 0.35, 0.09), Transform3D(turn, Vector3(c.x, (ground + top - 0.35) * 0.5, c.y)), "madera", ground)
			work.caja(Vector3(open + 0.9, 0.32, 0.56), Transform3D(turn, Vector3(c.x, top + 0.1, c.y)), "cantera", ground)
		else:
			work.caja(Vector3(step + 0.02, top - ground + 0.6, 0.34), Transform3D(turn, middle), "muro", ground, 0.28)
			work.caja(Vector3(step + 0.04, 0.12, 0.48), Transform3D(turn, Vector3(c.x, top + 0.05, c.y)), "ladrillo" if tone % 2 else "moldura", ground)
		# Machones en cada junta: sin ellos una barda larga es un muro liso
		var pier := Transform3D(turn, middle).translated_local(Vector3(-step * 0.5, 0.06, 0))
		work.caja(Vector3(0.38, top - ground + 0.78, 0.5), pier, "muro", ground, 0.15)
		work.caja(Vector3(0.48, 0.1, 0.6), pier.translated_local(Vector3(0, (top - ground + 0.78) * 0.5 + 0.04, 0)), "cantera", ground)
		var shape := BoxShape3D.new()
		shape.size = Vector3(step + 0.02, top - ground + 0.6, 0.34)
		_chocar(shape, Transform3D(turn, middle))
		if _rng.randf() < mata:
			var back := normal * _rng.randf_range(0.3, 0.7)
			work.mata(Vector3(c.x + back.x, top + _rng.randf_range(-0.2, 0.3), c.y + back.y), _rng.randf_range(0.7, 1.3), _rng)


# --- Banquetas -------------------------------------------------------------------------------

## Banqueta con guarnición siguiendo cada calle del barrio. Sale de la misma distancia a la calle que usan
## el pavimento, el radar y los lotes, cortada en celdas de un metro: la guarnición da vuelta en
## las esquinas y no se encima en los cruces.
func banquetas(area: Rect2, ancho := ANCHO, saltar := Callable()) -> void:
	if _suelo == null:
		return
	var nx := int(area.size.x)
	var nz := int(area.size.y)
	var o := area.position
	var d := PackedFloat32Array()
	d.resize((nx + 1) * (nz + 1))
	for z in nz + 1:
		for x in nx + 1:
			d[z * (nx + 1) + x] = StreetPlan.street_distance(o + Vector2(x, z))
	var lo := StreetPlan.AVENIDA
	var hi := lo + ancho
	var tools := {}
	for z in nz:
		for x in nx:
			var i := z * (nx + 1) + x
			var q := [d[i], d[i + 1], d[i + nx + 2], d[i + nx + 1]]
			var least := minf(minf(q[0], q[1]), minf(q[2], q[3]))
			var most := maxf(maxf(q[0], q[1]), maxf(q[2], q[3]))
			if most <= lo or least >= hi:
				continue
			var at := o + Vector2(x, z)
			if saltar.is_valid() and saltar.call(at + Vector2(0.5, 0.5)):
				continue
			var key := Vector2i((at / SECTOR_SUELO).floor())
			if not tools.has(key):
				tools[key] = _nueva_banqueta()
			var cell := [Vector3(at.x, q[0], at.y), Vector3(at.x + 1, q[1], at.y), Vector3(at.x + 1, q[2], at.y + 1), Vector3(at.x, q[3], at.y + 1)]
			var slope := Vector2(q[1] - q[0] + q[2] - q[3], q[3] - q[0] + q[2] - q[1])
			_celda(tools[key], cell, lo, hi, slope.normalized() if slope.length() > 0.01 else Vector2.RIGHT)
	for key: Vector2i in tools:
		var st: SurfaceTool = tools[key]
		st.index()
		var mesh := st.commit()
		if mesh.get_surface_count() == 0:
			continue
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = _suelo
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = 135.0
		node.visibility_range_end_margin = 10.0
		node.set_meta("movil", true)
		add_child(node)
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = mesh.create_trimesh_shape()
		body.add_child(shape)
		add_child(body)


func _nueva_banqueta() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


## Recorta un polígono (x, distancia, z) por una distancia
static func _corta(points: Array, limit: float, keep_above: bool) -> Array:
	var out := []
	for i in points.size():
		var a: Vector3 = points[i]
		var b: Vector3 = points[(i + 1) % points.size()]
		var ina := a.y >= limit if keep_above else a.y <= limit
		var inb := b.y >= limit if keep_above else b.y <= limit
		if ina:
			out.append(a)
		if ina != inb:
			var c := a.lerp(b, (limit - a.y) / (b.y - a.y))
			c.y = limit
			out.append(c)
	return out


func _celda(st: SurfaceTool, cell: Array, lo: float, hi: float, away: Vector2) -> void:
	var points := _corta(_corta(cell, lo, true), hi, false)
	if points.size() < 3:
		return
	var tops := []
	for p: Vector3 in points:
		tops.append(Vector3(p.x, CityGrid.ground_y(p.x, p.z) + ALTO, p.z))
	st.set_uv2(Vector2.ZERO)
	for i in range(1, points.size() - 1):
		var order := [tops[0], tops[i], tops[i + 1]]
		if ((order[2] - order[0]) as Vector3).cross(order[1] - order[0]).y < 0.0:
			order = [tops[0], tops[i + 1], tops[i]]
		for v: Vector3 in order:
			st.set_normal(CityTerrain.normal_at(v.x, v.z))
			st.add_vertex(v)
	var out := Vector3(away.x, 0.0, away.y)
	for i in points.size():
		var a: Vector3 = points[i]
		var b: Vector3 = points[(i + 1) % points.size()]
		if a.distance_squared_to(b) < 0.0004:
			continue
		var ta: Vector3 = tops[i]
		var tb: Vector3 = tops[(i + 1) % points.size()]
		if a.y == lo and b.y == lo:
			# Guarnición inclinada, como la de la cuadrícula: los coches la suben sin trabarse
			var qa := ta - out * 0.32
			var qb := tb - out * 0.32
			qa.y = CityGrid.ground_y(qa.x, qa.z) + 0.02
			qb.y = CityGrid.ground_y(qb.x, qb.z) + 0.02
			CityTerrain.quad(st, ta, tb, qb, qa, Vector3.UP * 0.6 - out, Vector2(1.0, 0.0))
		elif a.y == hi and b.y == hi:
			CityTerrain.quad(st, ta, tb, tb - Vector3.UP * 0.35, ta - Vector3.UP * 0.35, out, Vector2.ZERO)


## Losa de cantera de una plaza
func explanada(center: Vector2, half: Vector2, lift: float) -> void:
	var st := _nueva_banqueta()
	CityTerrain.patch(st, center, half, lift, 2.0)
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = _suelo
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 230.0
	node.set_meta("movil", true)
	add_child(node)


static var _pasto: StandardMaterial3D

## Prado con el pasto del juego, más verde que la tierra de los patios
func prado(center: Vector2, half: float, lift: float) -> void:
	if _pasto == null:
		_pasto = StandardMaterial3D.new()
		_pasto.albedo_texture = preload("res://assets/city/coast/grass_ground_diff_1k.jpg")
		_pasto.normal_enabled = true
		_pasto.normal_texture = preload("res://assets/city/coast/grass_ground_nor_gl_1k.jpg")
		_pasto.albedo_color = Color(0.60, 0.82, 0.42)
		_pasto.uv1_triplanar = true
		_pasto.uv1_world_triplanar = true
		_pasto.uv1_scale = Vector3.ONE * 0.31
		_pasto.roughness = 0.95
	var st := _nueva_banqueta()
	CityTerrain.patch(st, center, Vector2.ONE * half, lift, 2.0)
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = _pasto
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = 220.0
	node.set_meta("movil", true)
	add_child(node)


## Baja el verde encendido de los árboles de kit para que no griten junto a la cal
static func apagar_follaje() -> void:
	for id: String in ["fresno_1", "fresno_2", "fresno_3", "fresno_4", "fresno_5", "tabachin_1", "tabachin_2", "tabachin_3", "tabachin_4", "tabachin_5",
			"arbusto", "arbusto_grande", "arbusto_flores", "pino_1", "pino_2", "pino_3"]:
		var mesh := KitCatalog.mesh(id)
		if mesh == null:
			continue
		for s in mesh.get_surface_count():
			var own := mesh.surface_get_material(s) as StandardMaterial3D
			if own != null and own.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				own.albedo_color = Color(0.50, 0.42, 0.40)


## Bordillo de cantera alrededor de un prado
func bordillo(center: Vector2, half: float) -> void:
	for k in 4:
		var turn := Basis(Vector3.UP, k * PI * 0.5)
		for i in 3:
			var local := turn * Vector3((i - 1) * half * 2.0 / 3.0, 0.0, half)
			var p := center + Vector2(local.x, local.z)
			var y := CityGrid.ground_y(p.x, p.y)
			obra(center).caja(Vector3(half * 2.0 / 3.0 + 0.1, 0.55, 0.24), Transform3D(turn, Vector3(p.x, y + 0.1, p.y)), "cantera", y - 0.4)


# --- Lotes de los barrios que ya tenían su reparto ------------------------------------------------

const PARECIDOS := {
	"villa": ["quinta", "teja_corredor", "casona_patio", "alta_madera", "portal_teja", "vigia", "quinta", "teja_corredor"],
	"nave": ["bodega_larga", "bodega_hastiales", "bodega_larga", "bodega_hastiales", "aduana", "tejas"],
	"hotel": ["hotel_esquina", "portal_esquina", "mirador", "balcon_madera", "aduana"],
}


## Edificio colonial que toma el lugar de un modelo del catálogo anterior
static func parecido(model: String) -> String:
	var group := "hotel"
	if model.begins_with("villa") or model.begins_with("casa"):
		group = "villa"
	elif model.begins_with("nave") or model.begins_with("galpao") or model.begins_with("oficina") or model.begins_with("fabrica"):
		group = "nave"
	var list: Array = PARECIDOS[group]
	return list[posmod(hash(model), list.size())]


func lote(model: String, p: Vector2, yaw: float) -> void:
	edificio(parecido(model), p, yaw, PALETA.get(CityGrid.district(Vector3(p.x, 0.0, p.y)), "centro"))


# --- Utilería ---------------------------------------------------------------------------------

func suelto(id: String, p: Vector2, yaw := 0.0, size := 1.0, solid := false, banqueta := 0.0) -> void:
	var xform := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), CityGrid.lift(Vector3(p.x, banqueta, p.y)))
	var key := [Vector2i((p / SECTOR).floor()), id]
	if not _sueltos.has(key):
		_sueltos[key] = []
	(_sueltos[key] as Array).append(xform)
	if solid:
		_chocar(Colonial.forma(id), xform)


## Farolas alternadas en la orilla de la banqueta
func farolas(area: Rect2, every := 17.0, libre := Vector3.ZERO) -> void:
	for index in StreetPlan.segments.size():
		if StreetPlan.flags[index] & (StreetPlan.DECK | StreetPlan.SUNKEN | StreetPlan.GRID_EDGE):
			continue
		var edge := StreetPlan.segments[index]
		var a := Vector2(edge.x, edge.y)
		var b := Vector2(edge.z, edge.w)
		if not area.has_point((a + b) * 0.5):
			continue
		var length := a.distance_to(b)
		var along := (b - a) / length
		var normal := Vector2(-along.y, along.x)
		var side := 1.0
		var t := every * 0.4
		while t < length:
			var p := a + along * t + normal * side * (StreetPlan.half_widths[index] + 0.42)
			if StreetPlan.street_distance(p) > StreetPlan.AVENIDA + 0.3 and CityGrid.deck_y(p.x, p.y) == -INF and p.distance_to(Vector2(libre.x, libre.y)) > libre.z:
				suelto("farola", p, atan2(along.x, along.y), 1.0, false, ALTO)
			t += every
			side = -side


# --- Cierre ------------------------------------------------------------------------------------

## Texturas de calle y banqueta para shaders/surface.gdshader
static func vestir_suelo(material: ShaderMaterial) -> void:
	if _calles.is_empty():
		_calles = [Colonial.capas("calles_color"), Colonial.capas("calles_relieve")]
	material.set_shader_parameter("colonial", true)
	material.set_shader_parameter("calle_color", _calles[0])
	material.set_shader_parameter("calle_relieve", _calles[1])


func usar_suelo(material: ShaderMaterial) -> void:
	_suelo = material


## Publica lo que se fue juntando por sectores
func cerrar() -> void:
	for key: Vector2i in _obras:
		var mesh: ArrayMesh = (_obras[key] as ColonialObra).malla()
		if mesh == null:
			continue
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.use_custom_data = true
		multi.mesh = mesh
		multi.instance_count = 1
		multi.set_instance_transform(0, Transform3D.IDENTITY)
		multi.set_instance_color(0, Color.WHITE)
		var tint := Color(Colonial.CALES["centro"][posmod(key.x * 3 + key.y, 10)]).srgb_to_linear()
		multi.set_instance_custom_data(0, Color(tint.r, tint.g, tint.b, fposmod(key.x * 0.37 + key.y * 0.61, 1.0)))
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.material_override = Colonial.material()
		node.visibility_range_end = 140.0
		node.visibility_range_end_margin = 10.0
		node.set_meta("movil", true)
		add_child(node)
	_obras.clear()
	for key: Array in _sueltos:
		var list: Array = _sueltos[key]
		for level in 2:
			var multi := MultiMesh.new()
			multi.transform_format = MultiMesh.TRANSFORM_3D
			multi.use_colors = true
			multi.use_custom_data = true
			multi.mesh = Colonial.malla(String(key[1]) + ("_lejos" if level == 1 else ""))
			multi.instance_count = list.size()
			for i in list.size():
				multi.set_instance_transform(i, list[i])
				multi.set_instance_color(i, Color.WHITE)
				multi.set_instance_custom_data(i, Color(0.6, 0.5, 0.36, fposmod((list[i] as Transform3D).origin.x * 0.137, 1.0)))
			var node := MultiMeshInstance3D.new()
			node.multimesh = multi
			node.material_override = Colonial.material()
			node.visibility_range_begin = 30.0 if level == 1 else 0.0
			node.visibility_range_end = 30.0 if level == 0 else (170.0 if key[1] in ["kiosco", "fuente"] else 85.0)
			if level == 1:
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.set_meta("movil", true)
			add_child(node)
	_sueltos.clear()
	refresh_draw_distance()
