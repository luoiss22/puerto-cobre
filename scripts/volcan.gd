class_name Volcan
extends RefCounted

## Isla Brasa: tercera isla, al sur de Puerto Cobre, con el Volcán Tizón dormido al centro.
## Aquí solo vive el terreno: relieve, costa, campos de lava, cafetales en bancales, la
## explanada para la planta geotérmica y las carreteras. No hay edificios.
## Coordenadas en metros del mundo (X, Z); +Z es el sur, -Z el norte (hacia la ciudad).
##
## Se une a la ciudad por la Calzada del Tizón, un pedraplén bajo que sale de la avenida
## x = 260 en la calle del borde sur. CityGrid toma de aquí la altura y StreetPlan las calles.

const SEA_Y := Isla.SEA_Y
const SEABED := Isla.SEABED
## Centro de la costa y radio medio
const CENTER := Vector2(170, 1270)
const RADIUS := 640.0
## Centro del cráter, un poco al noroeste del centro de la isla
const VENT := Vector2(150, 1285)
## Borde del cráter: radio del filo, media anchura de la cresta plana y altura media
const RIM_R := 95.0
const RIM_FLAT := 9.0
const RIM_H := 176.0
## Fondo del cráter
const FLOOR_R := 32.0
const FLOOR_H := 138.0
## Radio de la base del cono, donde empieza la planicie costera
const BASE_R := 575.0
## Altura de la planicie costera
const PLAIN := 3.6
## Cono secundario (El Cerrito) en la falda sureste
const CINDER := Vector2(324, 1606)
const CINDER_R := 88.0
const CINDER_H := 34.0
## Calzada del Tizón: avenida de la ciudad donde arranca y nivel de su corona
const CAUSE_X := 260.0
const CAUSE_CITY := Vector2(260, 416)
const CAUSE_Y := SEA_Y + 3.4
const CAUSE_HALF := 11.0
## Coladas de lava: polilínea [ángulo en grados desde el cráter, distancia]
const FLOWS := [
	[[16.0, 122.0], [21.0, 200.0], [25.0, 280.0], [29.0, 380.0], [25.0, 470.0], [28.0, 580.0], [24.0, 680.0], [25.0, 780.0]],
	[[156.0, 122.0], [152.0, 210.0], [149.0, 300.0], [145.0, 400.0], [149.0, 500.0], [146.0, 610.0], [147.0, 780.0]],
]
## Media anchura de cada colada arriba y en el mar
const FLOW_HALF := Vector2(24.0, 105.0)
## Cafetales: ventana de ángulos (desde el cráter) y franja de alturas del cono
const COFFEE_DEG := Vector2(172.0, 248.0)
const COFFEE_BAND := Vector2(24.0, 118.0)
const TERRACE := 3.5
## Pendiente máxima de las carreteras
const GRADE := 0.095
const CACHE_CELL := 2.0

enum { ZONE = 17 }
const NAME := "ISLA BRASA"
const MAP_COLOR := "4a4038"

static var enabled := false
static var BOUNDS := Rect2()
static var AREA := Rect2()
static var _cache := PackedFloat32Array()
static var _cache_count := Vector2i.ZERO
static var _flows: Array[PackedVector2Array] = []
static var _flow_length := PackedFloat32Array()
static var _outline := PackedVector2Array()
## Máscara de lava horneada cada LAVA_CELL metros sobre BOUNDS: consultarla es diez veces más
## rápido que medir la distancia a las coladas
static var _lava := PackedFloat32Array()
static var _lava_count := Vector2i.ZERO
const LAVA_CELL := 4.0
## Explanada de Los Hervideros (sitio para la planta geotérmica): [centro, medio tamaño, giro, nivel]
static var pad_center := Vector2.INF
static var pad_half := Vector2(75.0, 30.0)
static var pad_angle := 0.0
static var pad_level := 0.0
const PAD_MARGIN := 52.0
## Del lado del cerro el corte se abre más, para que no quede una pared lisa detrás
const PAD_CUT_MARGIN := 95.0
## Ejes de las carreteras, para el mapa y las revisiones
static var ring := PackedVector2Array()
static var climb := PackedVector2Array()
static var crater_ring := PackedVector2Array()
static var coffee_road := PackedVector2Array()
static var causeway := PackedVector2Array()
static var pad_road := PackedVector2Array()
static var street_range := Vector2i.ZERO


static func refresh() -> void:
	enabled = Isla.enabled and Ajustes.entero("mapa", "volcan") != 0
	_outline = PackedVector2Array()
	pad_center = Vector2.INF
	_flows.clear()
	_flow_length = PackedFloat32Array()
	if not enabled:
		return
	for flow: Array in FLOWS:
		var line := PackedVector2Array()
		for node: Array in flow:
			line.append(VENT + Vector2.from_angle(deg_to_rad(node[0])) * float(node[1]))
		_flows.append(line)
		var total := 0.0
		for i in range(1, line.size()):
			total += line[i - 1].distance_to(line[i])
		_flow_length.append(total)
	var box := Rect2(outline()[0], Vector2.ZERO)
	for p in outline():
		box = box.expand(p)
	AREA = box
	# Margen para el fondo del mar y el arranque de la calzada junto al muro de la ciudad
	BOUNDS = box.grow(70.0).merge(Rect2(CAUSE_X - 60.0, CityGrid.border() - 16.0, 120.0, 80.0))
	BOUNDS.position = BOUNDS.position.snapped(Vector2.ONE * CACHE_CELL)
	_lava = PackedFloat32Array()
	_lava_count = Vector2i((BOUNDS.size / LAVA_CELL).ceil()) + Vector2i(2, 2)
	var baked := PackedFloat32Array()
	baked.resize(_lava_count.x * _lava_count.y)
	for row in _lava_count.y:
		for col in _lava_count.x:
			baked[row * _lava_count.x + col] = _lava_exact(BOUNDS.position + Vector2(col, row) * LAVA_CELL)
	_lava = baked


static func contains(p: Vector2) -> bool:
	return enabled and BOUNDS.has_point(p)


## Cuánto se ajusta el relieve a las calles: toda la isla y, en la franja de arena de la
## ciudad, el pasillo por donde la calzada sale de la calle del borde
static func shaping(p: Vector2) -> float:
	if not enabled:
		return 0.0
	if BOUNDS.has_point(p):
		return 1.0
	if p.y > CAUSE_CITY.y + 4.0 and p.y < BOUNDS.position.y + 4.0:
		return 1.0 - smoothstep(24.0, 40.0, absf(p.x - CAUSE_X))
	return 0.0


# --- Costa --------------------------------------------------------------------------------

static func _lobe(a: float, center: float, width: float) -> float:
	var d := angle_difference(a, center) / width
	return exp(-d * d)


## Cuánto de la costa en este ángulo es delta de lava (acantilado negro y recortado)
static func _lava_coast(a: float) -> float:
	return maxf(_lobe(a, 0.45, 0.3), _lobe(a, 2.55, 0.27))


## Cuánto de la costa en este ángulo es playa de arena negra (calas del norte, del sur y del poniente)
static func _beach_coast(a: float) -> float:
	return maxf(maxf(_lobe(a, -1.45, 0.3), _lobe(a, 1.78, 0.24)), _lobe(a, 3.4, 0.18) * 0.8)


static func shore_radius(a: float) -> float:
	var r := RADIUS + 40.0 * sin(2.0 * a + 0.7) + 26.0 * sin(3.0 * a - 1.1) + 15.0 * sin(5.0 * a + 2.3)
	# Las coladas entraron al mar y dejaron dos puntas
	r += 130.0 * _lobe(a, 0.45, 0.3) + 85.0 * _lobe(a, 2.55, 0.27)
	# Calas: la del norte mira a la ciudad y recibe la calzada
	r -= 72.0 * _lobe(a, -1.45, 0.24) + 55.0 * _lobe(a, 1.78, 0.2) + 30.0 * _lobe(a, 3.4, 0.16)
	# Orilla de lava recortada
	r += _lava_coast(a) * (9.0 * sin(13.0 * a) + 6.0 * sin(23.0 * a + 1.3) + 4.0 * sin(37.0 * a + 0.4))
	return r


## Distancia aproximada a la costa: positiva tierra adentro
static func shore(p: Vector2) -> float:
	var r := p - CENTER
	return shore_radius(r.angle()) - r.length()


# --- Relieve ------------------------------------------------------------------------------

## Cuánto del punto queda sobre una colada de lava (0 a 1)
static func lava(p: Vector2) -> float:
	if _lava.is_empty():
		return _lava_exact(p)
	var f := (p - BOUNDS.position) / LAVA_CELL
	var ix := floori(f.x)
	var iz := floori(f.y)
	if ix < 0 or iz < 0 or ix >= _lava_count.x - 1 or iz >= _lava_count.y - 1:
		return 0.0
	var tx := f.x - ix
	var tz := f.y - iz
	var i := iz * _lava_count.x + ix
	var top := lerpf(_lava[i], _lava[i + 1], tx)
	var bottom := lerpf(_lava[i + _lava_count.x], _lava[i + _lava_count.x + 1], tx)
	return lerpf(top, bottom, tz)


static func _lava_exact(p: Vector2) -> float:
	var best := 0.0
	# La colada nace afuera del filo: el cráter y su cresta quedan limpios
	if p.distance_squared_to(VENT) < pow(RIM_R + RIM_FLAT + 8.0, 2.0):
		return 0.0
	for f in _flows.size():
		var line := _flows[f]
		var walked := 0.0
		for i in range(1, line.size()):
			var a := line[i - 1]
			var b := line[i]
			var piece := a.distance_to(b)
			var closest := Geometry2D.get_closest_point_to_segment(p, a, b)
			var along := (walked + a.distance_to(closest)) / _flow_length[f]
			walked += piece
			# La colada se abre y se ondula al bajar
			var half := lerpf(FLOW_HALF.x, FLOW_HALF.y, along * along) * (1.0 + 0.18 * sin(along * 19.0 + f * 2.0))
			var d := closest.distance_to(p)
			if d < half:
				best = maxf(best, 1.0 - smoothstep(half * 0.62, half, d))
	return best


static func _rough(p: Vector2) -> float:
	# Malpaís: lomos de presión y bloques, sin patrón que se repita a la vista
	var a := sin(p.x * 0.33 + 0.9 * sin(p.y * 0.11)) * sin(p.y * 0.29 + 0.8 * sin(p.x * 0.13))
	var b := sin(p.x * 0.17 + p.y * 0.12) * sin(p.y * 0.21 - p.x * 0.09)
	var c := sin(p.x * 0.052 + p.y * 0.083) * 0.6
	return 0.8 * a + 0.5 * b + c


static func coffee(p: Vector2, cone: float) -> float:
	var deg := fposmod(rad_to_deg((p - VENT).angle()), 360.0)
	var window := smoothstep(COFFEE_DEG.x, COFFEE_DEG.x + 14.0, deg) * (1.0 - smoothstep(COFFEE_DEG.y - 14.0, COFFEE_DEG.y, deg))
	var band := smoothstep(COFFEE_BAND.x, COFFEE_BAND.x + 10.0, cone) * (1.0 - smoothstep(COFFEE_BAND.y - 12.0, COFFEE_BAND.y, cone))
	return window * band


## Altura del filo del cráter según el ángulo: más bajo al norte, por donde llega la carretera
static func rim_height(a: float) -> float:
	return RIM_H + 6.0 * sin(a + 1.9) + 2.0 * sin(3.0 * a + 0.5)


## Cono principal: cráter, cresta plana, laderas cóncavas con barrancas
static func cone(p: Vector2, with_gullies := true) -> float:
	var v := p - VENT
	var d := v.length()
	var a := v.angle()
	var rim := rim_height(a)
	if d < RIM_R - RIM_FLAT:
		# Embudo: pared de escoria que se tiende hacia el fondo plano
		var k := smoothstep(FLOOR_R, RIM_R - RIM_FLAT, d)
		var bowl := 2.5 * pow(1.0 - clampf(d / FLOOR_R, 0.0, 1.0), 2.0)
		return lerpf(FLOOR_H, rim, k * (0.35 + 0.65 * k)) - bowl
	var out := d - RIM_R - RIM_FLAT
	if out <= 0.0:
		return rim
	var base := BASE_R + 35.0 * sin(2.0 * a + 0.3) + 20.0 * sin(3.0 * a - 1.0)
	var t := clampf(out / (base - RIM_R - RIM_FLAT), 0.0, 1.0)
	var h := lerpf(rim, rim * pow(1.0 - t, 1.7), smoothstep(0.0, 14.0, out))
	# Lomas amplias que rompen el cono perfecto: más en la falda que en la cima
	h += 7.0 * t * (1.0 - t) * 4.0 * (sin(p.x * 0.011 + 1.3) * sin(p.y * 0.0093 - 0.6) + 0.5 * sin(p.x * 0.023 - p.y * 0.017))
	if with_gullies:
		# Barrancas radiales que serpentean poco y no tienen la misma hondura en todo el cono
		var wander := 0.18 * sin(d * 0.021 + a * 3.0) + 0.09 * sin(d * 0.047 - a * 5.0)
		var g := sin(11.0 * (a + wander) + 0.8 * sin(a * 3.0))
		var depth := 7.0 * (0.55 + 0.45 * sin(a * 4.0 + 0.7))
		# Fondo redondo y laderas tendidas: una V cerrada dejaba picos en la malla
		h -= depth * pow(sin(PI * t), 1.2) * (1.0 - smoothstep(0.0, 0.5, absf(g)))
	return h


static func _cinder(p: Vector2) -> float:
	var d := p.distance_to(CINDER)
	if d >= CINDER_R:
		return 0.0
	var t := d / CINDER_R
	var h := CINDER_H * pow(1.0 - t, 1.4)
	# Cráter chico en la punta
	h -= 9.0 * (1.0 - smoothstep(0.0, 0.2, t))
	return h


## Relieve de tierra firme sin la transición a la costa ni la explanada
static func _land(p: Vector2, with_gullies := true) -> float:
	var base := cone(p, with_gullies)
	var lava_w := lava(p)
	var c := coffee(p, base)
	var h := base
	if with_gullies and lava_w > 0.0:
		# En la colada las barrancas quedan sepultadas
		h = lerpf(h, cone(p, false), lava_w)
	if c > 0.0:
		# Los bancales solo donde la ladera es tendida; en lo empinado quedarían escalones de pared
		var radial := (p - VENT).normalized() * 2.0
		var slope := absf(cone(p + radial, false) - cone(p - radial, false)) / 4.0
		c *= 1.0 - smoothstep(0.24, 0.4, slope)
	if c > 0.0:
		var level := h / TERRACE
		var stepped := (floorf(level) + smoothstep(0.4, 1.0, level - floorf(level))) * TERRACE
		h = lerpf(h, stepped, c * 0.8)
	h += PLAIN + _cinder(p)
	h += lava_w * (3.6 + 1.3 * _rough(p))
	return h


## Distancia con signo al borde de la explanada (negativa adentro)
static func _pad_gap(p: Vector2) -> float:
	var local := (p - pad_center).rotated(-pad_angle)
	var q := local.abs() - pad_half
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0)


## Relieve natural de la isla y su fondo, sin carreteras
static func natural_y(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var r := p - CENTER
	var a := r.angle()
	var s := shore_radius(a) - r.length()
	var cliff := _lava_coast(a)
	var beach := _beach_coast(a)
	var h: float
	if s < 0.0:
		var slope := lerpf(lerpf(0.11, 0.05, beach), 0.42, cliff)
		h = maxf(SEABED, SEA_Y - 0.7 + s * slope)
	else:
		var land := _land(p)
		if pad_center != Vector2.INF:
			var gap := _pad_gap(p)
			var margin := PAD_CUT_MARGIN if land > pad_level else PAD_MARGIN
			if gap < margin:
				land = lerpf(pad_level, land, smoothstep(0.0, margin, gap))
		var reach := lerpf(lerpf(16.0, 52.0, beach), 5.0, cliff)
		# Las puntas de lava terminan en acantilado bajo; las calas en playa tendida
		h = lerpf(SEA_Y - 0.6, land, smoothstep(0.0, reach, s))
	# Pedraplén de la calzada: corona plana y taludes de roca hasta el fondo
	if absf(x - CAUSE_X) < 60.0 and z > CityGrid.border() - 20.0 and z < CENTER.y - 300.0:
		var side := absf(x - CAUSE_X) - CAUSE_HALF
		h = maxf(h, CAUSE_Y - maxf(side, 0.0) * 0.8)
	return h


# --- Altura horneada ----------------------------------------------------------------------

static func bake(shaped: Callable) -> void:
	_cache = PackedFloat32Array()
	if not enabled:
		return
	var count := Vector2i(ceili(BOUNDS.size.x / CACHE_CELL) + 1, ceili(BOUNDS.size.y / CACHE_CELL) + 1)
	var heights := PackedFloat32Array()
	heights.resize(count.x * count.y)
	for row in count.y:
		var z := BOUNDS.position.y + row * CACHE_CELL
		for column in count.x:
			heights[row * count.x + column] = shaped.call(BOUNDS.position.x + column * CACHE_CELL, z)
	_cache = heights
	_cache_count = count


static func cached_y(x: float, z: float) -> float:
	if _cache.is_empty():
		return NAN
	var fx := (x - BOUNDS.position.x) / CACHE_CELL
	var fz := (z - BOUNDS.position.y) / CACHE_CELL
	var ix := floori(fx)
	var iz := floori(fz)
	if ix < 0 or iz < 0 or ix >= _cache_count.x - 1 or iz >= _cache_count.y - 1:
		return NAN
	var tx := fx - ix
	var tz := fz - iz
	var w := _cache_count.x
	var i := iz * w + ix
	if tx + tz <= 1.0:
		return _cache[i] + (_cache[i + 1] - _cache[i]) * tx + (_cache[i + w] - _cache[i]) * tz
	var far := _cache[i + w + 1]
	return far + (_cache[i + w] - far) * (1.0 - tx) + (_cache[i + 1] - far) * (1.0 - tz)


static func heights() -> PackedFloat32Array:
	return _cache


static func cache_count() -> Vector2i:
	return _cache_count


# --- Carreteras ---------------------------------------------------------------------------

## Rasante propia (igual que en Isla Plata): nodos cada 8 m, relieve suavizado, pendiente
## limitada a GRADE y puntas a nivel con las calles a las que llegan.
static func _graded(coarse: Array, half: float) -> void:
	var points: Array = [coarse[0]]
	for i in range(1, coarse.size()):
		var a: Vector2 = coarse[i - 1]
		var b: Vector2 = coarse[i]
		var pieces := maxi(1, ceili(a.distance_to(b) / 8.0))
		for k in range(1, pieces + 1):
			points.append(a.lerp(b, float(k) / pieces) if k < pieces else b)
	var count := points.size()
	var walked := PackedFloat32Array([0.0])
	for i in range(1, count):
		walked.append(walked[i - 1] + (points[i - 1] as Vector2).distance_to(points[i]))
	var level := PackedFloat32Array()
	var fixed := []
	for p: Vector2 in points:
		fixed.append(StreetPlan.node_levels.has(p))
		# Nunca baja del agua: el relieve hace terraplén bajo la calle
		level.append(StreetPlan.node_levels.get(p, maxf(CityGrid.level_y(p.x, p.y), SEA_Y + 2.6)))
	var total := walked[count - 1]
	if absf(level[count - 1] - level[0]) > GRADE * 0.9 * total:
		for i in range(1, count - 1):
			if not fixed[i]:
				level[i] = lerpf(level[0], level[count - 1], walked[i] / total)
		fixed.fill(true)
	for _pass in 24:
		for i in range(1, count - 1):
			if not fixed[i]:
				level[i] = (level[i - 1] + level[i] * 2.0 + level[i + 1]) * 0.25
	for _pass in 3:
		for i in range(1, count):
			if not fixed[i]:
				var run := walked[i] - walked[i - 1]
				level[i] = clampf(level[i], level[i - 1] - GRADE * run, level[i - 1] + GRADE * run)
		for i in range(count - 2, -1, -1):
			if not fixed[i]:
				var run := walked[i + 1] - walked[i]
				level[i] = clampf(level[i], level[i + 1] - GRADE * run, level[i + 1] + GRADE * run)
		for i in range(1, count - 1):
			if not fixed[i]:
				level[i] = (level[i - 1] + level[i] * 2.0 + level[i + 1]) * 0.25
	for i in count:
		if not StreetPlan.node_levels.has(points[i]):
			StreetPlan.node_levels[points[i]] = level[i]
	StreetPlan.link_graded(points, half, func(at: Vector2) -> float: return CityGrid.level_y(at.x, at.y))


## Suaviza una polilínea (Chaikin) conservando sus puntas
static func _smooth(line: PackedVector2Array, passes: int, closed := false) -> PackedVector2Array:
	var result := line
	for _pass in passes:
		var next := PackedVector2Array()
		var n := result.size()
		if not closed:
			next.append(result[0])
		for i in (n if closed else n - 1):
			var a := result[i]
			var b := result[(i + 1) % n]
			next.append(a.lerp(b, 0.25))
			next.append(a.lerp(b, 0.75))
		if not closed:
			next.append(result[n - 1])
		result = next
	return result


## Afloja los quiebres de un camino recién trazado: promedio con sus vecinos, varias veces,
## sin mover las puntas. Quita los zigzags de menos de unos 30 m sin enderezar las curvas.
static func _relax(line: PackedVector2Array, passes: int) -> PackedVector2Array:
	var result := line.duplicate()
	for _pass in passes:
		var next := result.duplicate()
		for i in range(1, result.size() - 1):
			next[i] = (result[i - 1] + result[i] * 2.0 + result[i + 1]) * 0.25
		result = next
	return result


## Quita nodos para que queden a unos `spacing` metros
static func _resample(line: PackedVector2Array, spacing: float, closed := false) -> PackedVector2Array:
	var result := PackedVector2Array([line[0].round()])
	var carried := 0.0
	var n := line.size()
	for i in range(1, n + (1 if closed else 0)):
		var a := line[i - 1]
		var b := line[i % n]
		carried += a.distance_to(b)
		if carried >= spacing:
			result.append(b.round())
			carried = 0.0
	if not closed and result[-1] != line[n - 1].round():
		if result.size() > 1 and result[-1].distance_to(line[n - 1]) < spacing * 0.5:
			result[-1] = line[n - 1].round()
		else:
			result.append(line[n - 1].round())
	return result


static func _nearest_index(points: PackedVector2Array, p: Vector2) -> int:
	var best := 0
	for i in points.size():
		if points[i].distance_squared_to(p) < points[best].distance_squared_to(p):
			best = i
	return best


## Camino que sube (o baja) siguiendo el relieve a pendiente fija: en cada paso prueba
## direcciones entre la tangente al cono (en el sentido de giro) y 75° hacia adentro o hacia
## afuera, y toma la que sube `grade` respecto al suelo donde está. En la planicie, donde
## ninguna dirección sube tanto, se mete derecho hacia el cerro. Así entra y sale de las
## barrancas en curvas, como un camino de montaña.
static func _contour_walk(start: Vector2, grade: float, turn: float, stop: Callable, max_steps := 600, start_heading := Vector2.ZERO) -> PackedVector2Array:
	var path := PackedVector2Array([start])
	var p := start
	var step := 6.0
	var level := _land(p)
	var heading := start_heading
	for _i in max_steps:
		var radial := (p - VENT).normalized()
		var tangent := Vector2(-radial.y, radial.x) * turn
		var here := _land(p)
		# La rasante no se despega del suelo más de 1.5 m
		level = clampf(level + grade * step, here - 1.5, here + 1.5)
		var best_dir := tangent
		var best_err := INF
		for k in range(-15, 16):
			var phi := deg_to_rad(k * 5.0)
			# phi > 0 hacia el cráter
			var dir := (tangent * cos(phi) - radial * sin(phi)).normalized()
			var q := p + dir * step
			var err := absf(_land(q) - level) + absf(phi) * 0.04
			# Nada de ida y vuelta: no se regresa sobre el paso anterior
			if heading != Vector2.ZERO and absf(heading.angle_to(dir)) > deg_to_rad(80.0):
				continue
			if err < best_err:
				best_err = err
				best_dir = dir
		p += best_dir * step
		heading = best_dir
		level = lerpf(level, _land(p), 0.5)
		path.append(p)
		if stop.call(p, level):
			break
	return path


## Agrega las carreteras de la isla a StreetPlan
static func build_streets() -> void:
	ring = PackedVector2Array()
	climb = PackedVector2Array()
	crater_ring = PackedVector2Array()
	coffee_road = PackedVector2Array()
	causeway = PackedVector2Array()
	pad_road = PackedVector2Array()
	if not enabled:
		return
	var first := StreetPlan.segments.size()
	StreetPlan.active.append(ZONE)
	# Carretera de la Costa: vuelta completa a unos 55 m de la orilla, más adentro en las
	# playas para dejar la arena libre
	var loop := PackedVector2Array()
	for i in 120:
		var a := TAU * i / 120.0 - PI
		var inset := 56.0 + 20.0 * _beach_coast(a) + 26.0 * _lava_coast(a)
		loop.append(CENTER + Vector2.from_angle(a) * (shore_radius(a) - inset))
	loop = _resample(_smooth(loop, 3, true), 16.0, true)
	# Empieza en el punto más cercano a la llegada de la calzada
	var landing := Vector2(CAUSE_X, CENTER.y - shore_radius((Vector2(CAUSE_X, 700) - CENTER).angle()) - 10.0)
	var join := _nearest_index(loop, Vector2(CAUSE_X, landing.y + 60.0))
	ring = PackedVector2Array()
	for i in loop.size() + 1:
		ring.append(loop[(join + i) % loop.size()])
	# Calzada del Tizón: de la calle del borde sur, recta sobre el pedraplén, y una curva
	# suave hasta la Carretera de la Costa
	var b := CityGrid.border()
	causeway = PackedVector2Array([CAUSE_CITY, Vector2(CAUSE_X, b + 24.0), Vector2(CAUSE_X, landing.y - 40.0),
		Vector2(CAUSE_X, landing.y + 8.0), ring[0].lerp(Vector2(CAUSE_X, landing.y + 8.0), 0.5).round(), ring[0]])
	_graded(Array(causeway), StreetPlan.AVENIDA)
	_graded(Array(ring), StreetPlan.CALLE)
	# Camino al Cráter: sale de la costa al oriente de la calzada y sube en sentido horario
	# siguiendo el relieve hasta el filo
	var foot := ring[4]
	var walk := _contour_walk(foot, 0.082, 1.0, func(p: Vector2, level: float) -> bool:
		return p.distance_to(VENT) < RIM_R + RIM_FLAT + 3.0 or level > rim_height((p - VENT).angle()) - 1.0)
	climb = _resample(_smooth(_relax(walk, 14), 2), 12.0)
	climb[0] = foot
	# Anillo del cráter, sobre la cresta plana
	crater_ring = PackedVector2Array()
	for i in 25:
		crater_ring.append((VENT + Vector2.from_angle(TAU * i / 24.0) * RIM_R).round())
	crater_ring[-1] = crater_ring[0]
	var top := _nearest_index(crater_ring, climb[-1])
	climb.append(crater_ring[top])
	_graded(Array(climb), StreetPlan.CALLE)
	_graded(Array(crater_ring), StreetPlan.ANGOSTA)
	# Los Hervideros: explanada junto al camino a unos 45 m, del lado del cerro
	var pad_node := climb[0]
	for q in climb:
		pad_node = q
		if float(StreetPlan.node_levels.get(q, 0.0)) > 13.0:
			break
	var uphill := (VENT - pad_node).normalized()
	pad_angle = uphill.angle() + PI * 0.5
	pad_center = pad_node + uphill * (pad_half.y + 13.0)
	# Un poco arriba de la carretera: la entrada sube suave y el cerro se corta detrás
	var node_level := float(StreetPlan.node_levels.get(pad_node, 24.0))
	var total := 0.0
	for i in 25:
		var local := Vector2((i % 5 - 2) * pad_half.x * 0.45, (i / 5 - 2) * pad_half.y * 0.45).rotated(pad_angle)
		total += _land(pad_center + local)
	pad_level = clampf(total / 25.0, node_level + 1.0, node_level + 4.0)
	pad_road = PackedVector2Array([pad_node, (pad_node + uphill * 13.0).round(), (pad_center).round()])
	_graded(Array(pad_road), StreetPlan.CALLE)
	# Camino de los Cafetales: sale de la costa al noroeste, sube por los bancales hacia el
	# poniente y baja otra vez a la costa al suroeste
	var west := _nearest_index(ring, VENT + Vector2.from_angle(deg_to_rad(250.0)) * 600.0)
	var farm_foot := ring[west]
	var up := _contour_walk(farm_foot, 0.085, -1.0, func(p: Vector2, level: float) -> bool:
		var deg := fposmod(rad_to_deg((p - VENT).angle()), 360.0)
		return level > 74.0 or deg < 196.0, 260)
	var down := _contour_walk(up[-1], -0.075, -1.0, func(p: Vector2, level: float) -> bool:
		var deg := fposmod(rad_to_deg((p - VENT).angle()), 360.0)
		return level < 10.0 or deg < 150.0 or ring[_nearest_index(ring, p)].distance_to(p) < 34.0, 220, (up[-1] - up[-2]).normalized())
	var farm := up.duplicate()
	# Si la bajada no llega a la costa, el camino termina arriba, entre los bancales
	var back_down := ring[_nearest_index(ring, down[-1])].distance_to(down[-1]) < 40.0
	if back_down:
		farm.append_array(down.slice(1))
	coffee_road = _resample(_smooth(_relax(farm, 14), 2), 12.0)
	coffee_road[0] = farm_foot
	if back_down:
		var farm_end := ring[_nearest_index(ring, coffee_road[-1])]
		if coffee_road[-1].distance_to(farm_end) < 12.0:
			coffee_road[-1] = farm_end
		else:
			coffee_road.append(farm_end)
	_graded(Array(coffee_road), StreetPlan.CALLE)
	street_range = Vector2i(first, StreetPlan.segments.size())


# --- Mapa y nombres -----------------------------------------------------------------------

## Contorno de la costa para el mapa de pausa
static func outline() -> PackedVector2Array:
	if not _outline.is_empty():
		return _outline
	for i in 180:
		var a := TAU * i / 180.0 - PI
		_outline.append(CENTER + Vector2.from_angle(a) * shore_radius(a))
	return _outline


## Nombre del lugar para el HUD, o "" fuera de la isla
static func district(p: Vector2) -> String:
	if not enabled or not BOUNDS.has_point(p):
		return ""
	if absf(p.x - CAUSE_X) < 30.0 and shore(p) < 0.0 and p.y < CENTER.y - 400.0:
		return "CALZADA DEL TIZÓN"
	if shore(p) < -20.0:
		return "MAR DE BRASA"
	var d := p.distance_to(VENT)
	if d < RIM_R + 60.0:
		return "CRÁTER DEL TIZÓN"
	if pad_center != Vector2.INF and _pad_gap(p) < 30.0:
		return "LOS HERVIDEROS"
	if p.distance_to(CINDER) < CINDER_R + 20.0:
		return "EL CERRITO"
	if lava(p) > 0.4:
		return "EL MALPAÍS"
	if coffee(p, cone(p, false)) > 0.3:
		return "LOS CAFETALES"
	if shore(p) < 80.0:
		return "PLAYA NEGRA" if _beach_coast((p - CENTER).angle()) > 0.4 else "COSTA BRASA"
	return "VOLCÁN TIZÓN"


## Tipo de suelo para las llantas y las pisadas
static func ground(p: Vector2) -> CityGrid.Ground:
	if StreetPlan.street_distance(p) <= 9.0:
		return CityGrid.Ground.PAVEMENT
	if lava(p) > 0.4 or CityGrid.ground_y(p.x, p.y) < SEA_Y + 3.4 or p.distance_to(VENT) < RIM_R + 40.0:
		return CityGrid.Ground.DIRT
	return CityGrid.Ground.GRASS


## Rótulos de los parajes para el mapa
static func labels() -> Dictionary:
	if not enabled:
		return {}
	return {
		"LOS CAFETALES": VENT + Vector2.from_angle(deg_to_rad(212.0)) * 330.0,
		"EL MALPAÍS": VENT + Vector2.from_angle(deg_to_rad(40.0)) * 470.0,
		"PLAYA NEGRA": Vector2(CAUSE_X - 150.0, CENTER.y - shore_radius(-1.6) + 60.0),
		"EL CERRITO": CINDER + Vector2(0, 60),
	}


## Coladas de lava, para pintarlas en el mapa
static func flows() -> Array[PackedVector2Array]:
	return _flows


## Lugares para el mapa
static func places() -> Dictionary:
	if not enabled:
		return {}
	return {
		"Cráter del Tizón": VENT,
		"Los Hervideros": pad_center,
		"Calzada del Tizón": Vector2(CAUSE_X, (CityGrid.border() + CENTER.y - shore_radius(-1.45)) * 0.5),
	}
