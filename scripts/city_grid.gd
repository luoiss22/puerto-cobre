class_name CityGrid
extends RefCounted

## Cuadrícula de calles compartida por el mapa, el tráfico y la policía

const PITCH := 52.0
const ROAD_HALF := 7.0
const BLOCK_SIZE := 37.0
const SIDEWALK_Y := 0.125
const CROSSWALK_OFFSET := 8.8
const ASPHALT_HALF := ROAD_HALF + 0.3
const LAWN_HALF := 15.5
const PATH_HALF := 1.5

enum Ground { PAVEMENT, GRASS, DIRT }

static var _park_cells := {}
static var _street_limit := 0.0
static var _pad := Vector2.INF
static var _pad_height := 0.0


## El rectángulo entre la parroquia y el mercado comparte una cota plana.
## Las cimas coinciden con cruces transitables y las pendientes se suavizan al llegar.
const CENTER_HEIGHT := 12.0
## Cima del Cerro de la Cruz con margen
const MAX_GROUND_Y := 80.0
## Las alturas se calculan una vez en esta cuadrícula, la misma de la colisión
const CACHE_CELL := 2.0

static var _cache := PackedFloat32Array()
static var _cache_count := 0
static var _cache_origin := 0.0
## Barrios donde el relieve se ajusta a las calles
const SHAPED := [StreetPlan.HILLS, StreetPlan.HISTORICO, StreetPlan.CERRO, StreetPlan.POPULAR, StreetPlan.FABRIL, StreetPlan.LOMAS]
## Pendiente máxima de los taludes junto a las calles (unos 30 grados): se puede caminar y bajar del coche
const BANK := 0.58
const BANK_REACH := 34.0
## Metros planos más allá de la orilla antes de que empiece el talud
const SHOULDER := 0.8
const SHAPE_BIN := 20.0
static var _shapers: Array[Array] = []
static var _shape_bins := {}
## Para las calles que siguen al relieve: diferencia entre el nivel de cada
## extremo (si ahí llega una calle de rasante fija) y el relieve, que se reparte
## a lo largo del tramo para no dejar un escalón en el cruce.
static var _shaper_offsets := PackedVector2Array()
## Entradas del estadio con rasante propia: el relieve toma su nivel en la
## calzada y vuelve al de la explanada a ARENA_BANK metros de la orilla
static var _arena_ramps: Array[Array] = []
const ARENA_BANK := 10.0
## Relieve a lo largo de esas mismas calles, muestreado cada PROFILE_STEP metros
static var _shaper_profiles: Array[PackedFloat32Array] = []
const PROFILE_STEP := 2.0
static var _pads_by_row := {}
## Explanadas con el margen ya ensanchado para que la orilla no pase de PAD_GRADE
static var _pads: Array[Array] = []
## Pendiente máxima de la rampa que une una explanada con el relieve
const PAD_GRADE := 0.12
const PAD_MARGIN_MAX := 52.0
## Tramos de escalinata entre dos calles: [desde, hasta, media anchura, Vector2(nivel desde, nivel hasta)]
static var flights: Array[Array] = []


const Horneado := preload("res://scripts/horneado.gd")


static func prepare_terrain() -> void:
	_cache = PackedFloat32Array()
	_border_cache = border()
	Isla.refresh()
	Volcan.refresh()
	Cardenillo.refresh()
	Ensanche.refresh()
	GranPlata.refresh()
	# Al hornear el relieve solo interesan las explanadas que alcanzan esta fila.
	_pads_by_row.clear()
	_prepare_pads()
	for pad: Array in _pads:
		var center: Vector2 = pad[0]
		var half: Vector2 = pad[1]
		var reach := half.y + float(pad[2])
		for row in range(floori((center.y - reach) / PITCH), floori((center.y + reach) / PITCH) + 1):
			if not _pads_by_row.has(row):
				_pads_by_row[row] = []
			_pads_by_row[row].append(pad)
	StreetPlan.build(roads())
	# Isla Plata, al otro lado del estrecho
	Isla.build_streets()
	# Isla Brasa, al sur, unida por el Puente del Tizón
	Volcan.build_streets()
	Costa.build_streets()
	# Isla Cardenillo, al sureste, unida a Isla Plata por la Calzada del Aro
	Cardenillo.build_streets()
	# Tierra nueva al poniente y al norte, pegada a la ciudad
	Ensanche.build_streets()
	# La Isla Amurallada, al oriente de Isla Plata
	GranPlata.build_streets()
	var landing := helipad()
	_pad = Vector2(landing.x, landing.z)
	_pad_height = _natural_y(landing.x, landing.z)
	_prepare_shapers()
	# Hornear el relieve tarda unos 14 s y siempre da lo mismo: se guarda y solo se repite si
	# cambian los scripts del terreno o los ajustes del mapa
	Horneado.sellar([_shapers, _shaper_offsets, _shaper_profiles, _pads, _arena_ramps, _pad, _pad_height, border(),
		Isla.enabled, Volcan.enabled, Volcan.sites, Volcan.pad_center, Volcan.pad_half, Volcan.pad_angle, Volcan.pad_level,
		Volcan.tunnel_from, Volcan.tunnel_dir, Volcan.tunnel_len, Volcan.tunnel_mouths, Volcan.tunnel_levels, Cardenillo.enabled, Ensanche.enabled, GranPlata.enabled, Costa.feria])
	var saved := Horneado.leer("relieve")
	if saved.size() == 12:
		_cache_origin = saved[0]
		_cache_count = saved[1]
		_cache = saved[2]
		Isla._cache = saved[3]
		Isla._cache_count = saved[4]
		Volcan._cache = saved[5]
		Volcan._cache_count = saved[6]
		Volcan.cover = saved[7]
		Ensanche._cache = saved[8]
		Ensanche._cache_count = saved[9]
		GranPlata._cache = saved[10]
		GranPlata._cache_count = saved[11]
		return
	_bake_heights(border() + 6.0)
	Isla.bake(func(x: float, z: float) -> float: return _shaped_y(x, z))
	Volcan.bake(_volcan_y)
	Ensanche.bake(func(x: float, z: float) -> float: return _shaped_y(x, z))
	GranPlata.bake(func(x: float, z: float) -> float: return _shaped_y(x, z))
	Horneado.guardar("relieve", [_cache_origin, _cache_count, _cache, Isla._cache, Isla._cache_count,
		Volcan._cache, Volcan._cache_count, Volcan.cover, Ensanche._cache, Ensanche._cache_count, GranPlata._cache, GranPlata._cache_count])


## Altura para hornear Isla Brasa. Lejos de las carreteras y del muro de la ciudad el
## resultado de _shaped_y es el relieve natural de la isla, que se calcula directo: así el
## horneado de su cuadrícula, cuatro veces la de Isla Plata, no tarda el doble que el resto.
static func _volcan_y(x: float, z: float) -> float:
	if z < _border_cache + 80.0:
		return _shaped_y(x, z)
	# Aquí _shaped_y se reduce a esto: sin explanadas de la ciudad, estadio, dren ni helipuerto
	var natural := maxf(Isla.SEABED, Volcan.natural_y(x, z))
	var p := Vector2(x, z)
	if _shape_bins.has(Vector2i((p / SHAPE_BIN).floor())):
		return _banked(p, natural)
	return natural


## Ensancha el margen de cada explanada hasta que su rampa hacia el relieve
## natural quede bajo PAD_GRADE en todo el contorno. Una rampa smoothstep de
## desnivel D en m metros tiene pendiente máxima 1.5·D/m.
static func _prepare_pads() -> void:
	_pads.clear()
	for pad: Array in StreetLayouts.PADS:
		var center: Vector2 = pad[0]
		var half: Vector2 = pad[1]
		# Cuarto elemento opcional: un punto de referencia cuyo relieve fija el
		# nivel, o directamente el nivel en metros
		var reference := center
		var level := NAN
		if pad.size() > 3 and pad[3] is float:
			level = pad[3]
		elif pad.size() > 3:
			reference = pad[3]
		var margin: float = pad[2]
		# En los barrios con cerro las calles ya cortan la ladera a nivel; ensanchar
		# ahí aplanaría la cumbre del Cerro de la Cruz.
		var shaped := false
		for id: int in SHAPED:
			if (StreetPlan.AREAS[id] as Rect2).grow(-1.0).has_point(center):
				shaped = true
		if is_nan(level) and not shaped and pad.size() <= 3:
			# En la cuadrícula la explanada queda al nivel medio de las calles que la
			# rodean: así ninguna esquina queda muy por encima o por debajo del cruce.
			var total := 0.0
			for i in 32:
				var ring := _pad_ring(center, half, 9.0, TAU * i / 32.0)
				total += _natural_y(ring.x, ring.y)
			level = total / 32.0
		if is_nan(level):
			level = _natural_y(reference.x, reference.y)
		while not shaped and margin < PAD_MARGIN_MAX and not _pad_blend_ok(center, half, level, margin):
			margin += 2.0
		# Quinto elemento: nivel de la explanada, calculado una sola vez
		var effective := [center, half, minf(margin, PAD_MARGIN_MAX), reference, level]
		_pads.append(effective)


## La rampa de la orilla no debe pasar de PAD_GRADE, salvo donde el cerro
## ya es más empinado: ahí puede quedar a lo sumo un poco más inclinada que él.
static func _pad_blend_ok(center: Vector2, half: Vector2, level: float, margin: float) -> bool:
	for i in 24:
		var angle := TAU * i / 24.0
		var natural_max := 0.0
		var blended_max := 0.0
		var previous_n := _natural_y_at_ring(center, half, 0.0, angle)
		var previous_h := level
		var g := 1.0
		while g <= margin + 2.0:
			var n := _natural_y_at_ring(center, half, g, angle)
			var h := lerpf(level, n, smoothstep(0.0, margin, g))
			natural_max = maxf(natural_max, absf(n - previous_n))
			blended_max = maxf(blended_max, absf(h - previous_h))
			previous_n = n
			previous_h = h
			g += 1.0
		if blended_max > maxf(PAD_GRADE, natural_max * 1.35):
			return false
	return true


static func _natural_y_at_ring(center: Vector2, half: Vector2, gap: float, angle: float) -> float:
	var p := _pad_ring(center, half, gap, angle)
	return _natural_y(p.x, p.y)


## Punto del contorno redondeado que queda a `gap` metros de la explanada
static func _pad_ring(center: Vector2, half: Vector2, gap: float, angle: float) -> Vector2:
	var direction := Vector2.from_angle(angle)
	var corner := Vector2(signf(direction.x) * half.x, signf(direction.y) * half.y)
	return center + corner + direction * gap


## Distancia a la orilla de una explanada con esquinas redondeadas: sin el
## pliegue diagonal que dejaba max(dx, dz) en las calles que pasan junto a ella
static func _pad_gap(x: float, z: float, center: Vector2, half: Vector2) -> float:
	var d := Vector2(absf(x - center.x) - half.x, absf(z - center.y) - half.y)
	return Vector2(maxf(d.x, 0.0), maxf(d.y, 0.0)).length() + minf(maxf(d.x, d.y), 0.0)


## La altura final suma tres cosas al relieve natural: explanadas planas,
## calles que cortan la ladera a nivel de un lado al otro y el dren.
static func _bake_heights(half: float) -> void:
	var count := ceili(half / CACHE_CELL) * 2 + 1
	var origin := -float(count - 1) * 0.5 * CACHE_CELL
	var heights := PackedFloat32Array()
	heights.resize(count * count)
	for row in count:
		var z := origin + row * CACHE_CELL
		for column in count:
			var x := origin + column * CACHE_CELL
			heights[row * count + column] = _shaped_y(x, z)
	_cache_origin = origin
	_cache_count = count
	_cache = heights


static func ground_y(x: float, z: float) -> float:
	if _cache_count > 0:
		var fx := (x - _cache_origin) / CACHE_CELL
		var fz := (z - _cache_origin) / CACHE_CELL
		var ix := floori(fx)
		var iz := floori(fz)
		if ix >= 0 and iz >= 0 and ix < _cache_count - 1 and iz < _cache_count - 1:
			var tx := fx - ix
			var tz := fz - iz
			var i := iz * _cache_count + ix
			# La colisión parte cada celda en dos triángulos: se sigue la misma diagonal
			if tx + tz <= 1.0:
				return _cache[i] + (_cache[i + 1] - _cache[i]) * tx + (_cache[i + _cache_count] - _cache[i]) * tz
			var far := _cache[i + _cache_count + 1]
			return far + (_cache[i + _cache_count] - far) * (1.0 - tx) + (_cache[i + 1] - far) * (1.0 - tz)
	if Isla.enabled:
		var nueva := Ensanche.cached_y(x, z)
		if not is_nan(nueva):
			return nueva
		var island := Isla.cached_y(x, z)
		if not is_nan(island):
			return island
		var grande := GranPlata.cached_y(x, z)
		if not is_nan(grande):
			return grande
		# El recuadro de Isla Brasa tapa parte del de Cardenillo: donde se enciman manda la tierra
		var volcano := Volcan.cached_y(x, z)
		var islet := Cardenillo.cached_y(x, z)
		if not is_nan(islet):
			return islet if is_nan(volcano) else maxf(islet, volcano)
		if not is_nan(volcano):
			return volcano
	return _shaped_y(x, z)


## Altura de la superficie transitable más cercana a `near_y`: el suelo o la losa de un puente
static func surface_y(x: float, z: float, near_y: float) -> float:
	var piso := Presa.piso(Vector2(x, z), near_y)
	if piso > -INF:
		return piso
	var muralla := Muralla.piso(Vector2(x, z), near_y)
	if muralla > -INF:
		return muralla
	var ground := ground_y(x, z)
	var deck := deck_y(x, z)
	if deck > ground and absf(deck - near_y) < absf(ground - near_y):
		return deck
	# El anillo del cráter pasa por arriba del Túnel del Tizón
	var roof := Volcan.roof_y(x, z) if Volcan.enabled else -INF
	if roof > ground and absf(roof - near_y) < absf(ground - near_y):
		return roof
	return ground


## Los puentes que tocan cada cuadro de 24 m. Coches y peatones preguntan por la losa decenas de veces por paso, y
## recorrer los puentes de todo el mapa cada vez era lo más pesado del juego
const DECK_CELL := 24.0
static var _deck_cells := {}
static var _deck_count := -1


static func _index_decks() -> void:
	var cells := {}
	var count := StreetPlan.decks.size()
	for i in count:
		var deck: Array = StreetPlan.decks[i]
		var a: Vector2 = deck[0]
		var b: Vector2 = deck[1]
		var reach := Vector2.ONE * (float(deck[2]) + 0.01)
		var from := ((a.min(b) - reach) / DECK_CELL).floor()
		var to := ((a.max(b) + reach) / DECK_CELL).floor()
		for x in range(int(from.x), int(to.x) + 1):
			for z in range(int(from.y), int(to.y) + 1):
				var key := Vector2i(x, z)
				if not cells.has(key):
					cells[key] = []
				(cells[key] as Array).append(deck)
	# Se arma aparte y se cambia de un jalón: también preguntan los hilos que arman las islas
	_deck_cells = cells
	_deck_count = count


## Altura de la losa del puente que pasa por (x, z), o -INF si no hay
static func deck_y(x: float, z: float) -> float:
	if Isla.enabled and x >= Isla.BRIDGE_START.x:
		return maxf(maxf(Isla.deck_y(x, z), Cardenillo.deck_y(x, z)), GranPlata.deck_y(x, z))
	if Volcan.enabled:
		var tizon := Volcan.deck_y(x, z)
		if tizon > -INF:
			return tizon
	var p := Vector2(x, z)
	# Un puente de varios tramos: manda el tramo cuya proyección cae dentro, no el
	# primero cuyo extremo quede cerca
	var fallback := -INF
	var nearest := INF
	if _deck_count != StreetPlan.decks.size():
		_index_decks()
	for deck: Array in _deck_cells.get(Vector2i(floori(x / DECK_CELL), floori(z / DECK_CELL)), []):
		var a: Vector2 = deck[0]
		var b: Vector2 = deck[1]
		var at := Geometry2D.get_closest_point_to_segment(p, a, b)
		if at.distance_to(p) <= float(deck[2]):
			var t := a.distance_to(at) / a.distance_to(b)
			var level := 0.0
			if deck.size() > 3:
				var ends: Vector2 = deck[3]
				level = lerpf(ends.x, ends.y, t)
			else:
				level = lerpf(_road_level(a), _road_level(b), t)
			if t > 0.0001 and t < 0.9999:
				return level
			# Justo en la unión de dos tramos manda el extremo más cercano
			# En los de rasante fija, más allá de la punta ya es suelo
			if deck.size() > 3 and absf((p - at).dot((b - a).normalized())) > 1.2:
				continue
			if at.distance_squared_to(p) < nearest:
				nearest = at.distance_squared_to(p)
				fallback = level
	return fallback


## Nivel del suelo en un extremo de un puente, donde apoya en la orilla
static func _road_level(p: Vector2) -> float:
	return _flat_y(p.x, p.y)



static func _shaped_y(x: float, z: float) -> float:
	var height := _flat_y(x, z)
	var p := Vector2(x, z)
	var weight := _shape_weight(p)
	if weight > 0.0:
		height = lerpf(height, _banked(p, height), weight)
		if Ensanche.enabled:
			height = Presa.tajo(p, height)
	if not _arena_ramps.is_empty() and _outside(StreetPlan.AREAS[StreetPlan.ARENA], p) < ARENA_BANK + StreetPlan.AVENIDA + 1.0:
		height = _arena_ramp_y(p, height)
	if StreetPlan.FABRIL in StreetPlan.active:
		height -= StreetLayouts.dren_depth(p)
	if Costa.activa():
		height = Costa.carve(p, height)
	if absf(z - _pad.y) < 26.0 and absf(x - _pad.x) < 26.0:
		var distance := p.distance_to(_pad)
		return lerpf(_pad_height, height, smoothstep(11.0, 26.0, distance))
	return height


static func _arena_ramp_y(p: Vector2, height: float) -> float:
	var best := INF
	var level := height
	for ramp: Array in _arena_ramps:
		var a: Vector2 = ramp[0]
		var b: Vector2 = ramp[1]
		var closest := Geometry2D.get_closest_point_to_segment(p, a, b)
		# Detrás del cruce con la cuadrícula manda la calle de la cuadrícula
		var inner := (StreetPlan.AREAS[StreetPlan.ARENA] as Rect2).grow(-1.0)
		if (closest == a and not inner.has_point(a)) or (closest == b and not inner.has_point(b)):
			continue
		var beyond := closest.distance_to(p) - float(ramp[2])
		if beyond < best:
			best = beyond
			var ends: Vector2 = ramp[3]
			level = lerpf(ends.x, ends.y, clampf(a.distance_to(closest) / maxf(0.001, a.distance_to(b)), 0.0, 1.0))
	if best >= ARENA_BANK:
		return height
	return lerpf(level, height, smoothstep(SHOULDER, ARENA_BANK, best))


## Cuánto se ajusta el relieve a las calles: entero dentro de los barrios con
## cerro y se desvanece a unos metros de su borde, sin tocar playa ni estadio.
static func _shape_weight(p: Vector2) -> float:
	var weight := 0.0
	for id: int in SHAPED:
		if id not in StreetPlan.active:
			continue
		var outside := _outside(StreetPlan.area(id), p)
		weight = maxf(weight, 1.0 - smoothstep(4.0, 24.0, outside))
	if Isla.contains(p) or GranPlata.contains(p):
		return 1.0
	weight = maxf(weight, maxf(Volcan.shaping(p), Ensanche.shaping(p)))
	if weight >= 1.0:
		return 1.0
	if weight > 0.0:
		for id: int in [StreetPlan.COAST, StreetPlan.ARENA]:
			if id in StreetPlan.active:
				weight *= smoothstep(0.0, 16.0, _outside(StreetPlan.area(id), p))
	return weight


static func _outside(rect: Rect2, p: Vector2) -> float:
	var dx := maxf(rect.position.x - p.x, p.x - rect.end.x)
	var dz := maxf(rect.position.y - p.y, p.y - rect.end.y)
	return maxf(maxf(dx, dz), 0.0)


## Las calles quedan a nivel de un lado al otro y el cerro baja hasta ellas en
## taludes de pendiente fija. Cuando dos calles a distinta altura quedan tan
## cerca que los taludes no caben, la ladera entre ellas es una rampa recta.
static func _banked(p: Vector2, natural: float) -> float:
	var key := Vector2i((p / SHAPE_BIN).floor())
	if not _shape_bins.has(key):
		return natural
	var low := -INF
	var high := INF
	var low_level := 0.0
	var low_run := 0.0
	var high_level := 0.0
	var high_run := 0.0
	# Donde dos calzadas se enciman (un cruce, una bifurcación) se mezclan sus
	# niveles según qué tan adentro de cada una queda el punto, sin escalones.
	var inside_sum := 0.0
	var inside_weight := 0.0
	# En la isla las calles vienen en tramos de 8 m: un tramo vecino cuenta solo cerca de su
	# extremo, porque su nivel ahí ya no cambia y aplanaba el centro de cada tramo en serrucho
	var island := Isla.contains(p) or Volcan.contains(p) or Ensanche.contains(p) or GranPlata.contains(p)
	var loose_sum := 0.0
	var loose_weight := 0.0
	for index: int in _shape_bins[key]:
		var shaper: Array = _shapers[index]
		var a: Vector2 = shaper[0]
		var b: Vector2 = shaper[1]
		var closest := Geometry2D.get_closest_point_to_segment(p, a, b)
		var beyond := closest.distance_to(p) - float(shaper[2])
		if shaper.size() > 4:
			var half: Vector2 = shaper[4]
			beyond = maxf(absf(p.x - a.x) - half.x, absf(p.y - a.y) - half.y)
		if beyond > BANK_REACH:
			continue
		var level := _shaper_level(shaper, closest, index)
		if beyond < SHOULDER:
			var depth := SHOULDER - beyond
			if island and shaper.size() <= 4:
				loose_sum += level * depth
				loose_weight += depth
				var length_sq := a.distance_squared_to(b)
				if length_sq > 0.0001:
					var t := (p - a).dot(b - a) / length_sq
					var overshoot := maxf(-t, t - 1.0) * sqrt(length_sq)
					depth *= clampf(1.0 - overshoot / 1.0, 0.0, 1.0)
			inside_sum += level * depth
			inside_weight += depth
			continue
		var run := _bank_run(beyond)
		if level - BANK * run > low:
			low = level - BANK * run
			low_level = level
			low_run = run
		if level + BANK * run < high:
			high = level + BANK * run
			high_level = level
			high_run = run
	if inside_weight > 0.05:
		return inside_sum / inside_weight
	if loose_weight > 0.0:
		return loose_sum / loose_weight
	if inside_weight > 0.0:
		return inside_sum / inside_weight
	if low <= high:
		return clampf(natural, low, high)
	return lerpf(low_level, high_level, low_run / maxf(0.001, low_run + high_run))


## Distancia horizontal que cuenta para el talud: un hombro plano junto a la
## orilla y una curva suave antes de la pendiente
static func _bank_run(beyond: float) -> float:
	var e := beyond - SHOULDER
	if e <= 0.0:
		return 0.0
	if e < 1.5:
		return e * e / 3.0
	# Lejos de la calle el talud se abre rápido para no dejar un escalón donde deja de contar
	var far := maxf(0.0, beyond - 22.0) / 10.0
	return e - 0.75 + far * far * 18.0


static func _shaper_level(shaper: Array, at: Vector2, index: int) -> float:
	var ends: Vector2 = shaper[3]
	var a: Vector2 = shaper[0]
	var b: Vector2 = shaper[1]
	var t := clampf(a.distance_to(at) / maxf(0.001, a.distance_to(b)), 0.0, 1.0)
	if is_nan(ends.x):
		var offset := _shaper_offsets[index]
		var profile := _shaper_profiles[index]
		var natural := 0.0
		if profile.is_empty():
			natural = _flat_y(at.x, at.y)
		else:
			var f := t * (profile.size() - 1)
			var i := mini(floori(f), profile.size() - 2) if profile.size() > 1 else 0
			natural = profile[i] if profile.size() == 1 else lerpf(profile[i], profile[i + 1], f - i)
		return natural + lerpf(offset.x, offset.y, t)
	return lerpf(ends.x, ends.y, t)


## Junta las calles que dan forma al relieve y parte las escalinatas en tramos
## entre calle y calle, cada uno con su propia rampa.
static func _prepare_shapers() -> void:
	_shapers.clear()
	_shaper_offsets.clear()
	_shaper_profiles.clear()
	_arena_ramps.clear()
	_shape_bins.clear()
	flights.clear()
	for index in StreetPlan.segments.size():
		if StreetPlan.flags[index] & (StreetPlan.DECK | StreetPlan.SUNKEN | StreetPlan.TUNEL):
			continue
		var edge := StreetPlan.segments[index]
		var a := Vector2(edge.x, edge.y)
		var b := Vector2(edge.z, edge.w)
		var mid := (a + b) * 0.5
		var area := StreetPlan.zone(mid)
		if area == StreetPlan.ARENA and not is_nan(StreetPlan.levels[index].x):
			_arena_ramps.append([a, b, StreetPlan.half_widths[index], StreetPlan.levels[index]])
			continue
		# Una calle que sale de un barrio con cerro cruza su talud: también cuenta
		if area not in SHAPED and maxf(_shape_weight(mid), maxf(_shape_weight(a), _shape_weight(b))) <= 0.0:
			continue
		_add_shaper([a, b, StreetPlan.half_widths[index], StreetPlan.levels[index]])
	_link_free_roads()
	var roads := _shapers.size()
	for stair: Array in StreetPlan.stairs:
		var from: Vector2 = stair[0]
		var to: Vector2 = stair[1]
		var half: float = float(stair[2]) * 0.5
		var length := from.distance_to(to)
		var samples := maxi(2, ceili(length / 0.5))
		var start := -1.0
		for i in samples + 1:
			var t := float(i) / samples
			var p := from.lerp(to, t)
			var on_road := _road_beyond(p, roads) < 0.6
			if not on_road and start < 0.0:
				start = t
			if start >= 0.0 and (on_road or i == samples):
				var a := from.lerp(to, start)
				var b := p
				if a.distance_to(b) > 3.0:
					var levels := Vector2(_road_surface(a, roads), _road_surface(b, roads))
					flights.append([a, b, half, levels])
				start = -1.0
	for flight: Array in flights:
		_add_shaper([flight[0], flight[1], float(flight[2]) + 0.6, flight[3]])
	# Las explanadas también cuentan: así ninguna calle cercana les come la orilla
	for pad: Array in _pads:
		var center: Vector2 = pad[0]
		if StreetPlan.zone(center) not in SHAPED:
			continue
		var half: Vector2 = pad[1]
		var level: float = pad[4]
		# Quinto elemento: media planta del rectángulo, para que las esquinas también queden planas
		_add_shaper([center, center, maxf(half.x, half.y) * 1.42 + 1.0, Vector2(level, level), half + Vector2.ONE])


## Las calles que siguen al relieve se enganchan al nivel de las calles de
## rasante fija con las que se cruzan en sus extremos.
static func _link_free_roads() -> void:
	for index in _shapers.size():
		var shaper: Array = _shapers[index]
		if not is_nan((shaper[3] as Vector2).x):
			continue
		var offsets := Vector2.ZERO
		for side in 2:
			var end: Vector2 = shaper[side]
			var key := Vector2i((end / SHAPE_BIN).floor())
			for other_index: int in _shape_bins.get(key, []):
				var other: Array = _shapers[other_index]
				var levels: Vector2 = other[3]
				if other_index == index or is_nan(levels.x):
					continue
				var closest := Geometry2D.get_closest_point_to_segment(end, other[0], other[1])
				if closest.distance_to(end) < 0.05:
					offsets[side] = _shaper_level(other, closest, other_index) - _flat_y(end.x, end.y)
					break
		_shaper_offsets[index] = offsets
		var a: Vector2 = shaper[0]
		var b: Vector2 = shaper[1]
		var steps := maxi(1, ceili(a.distance_to(b) / PROFILE_STEP))
		var profile := PackedFloat32Array()
		for i in steps + 1:
			var at := a.lerp(b, float(i) / steps)
			profile.append(_flat_y(at.x, at.y))
		_shaper_profiles[index] = profile


static func _add_shaper(shaper: Array) -> void:
	var index := _shapers.size()
	_shapers.append(shaper)
	_shaper_offsets.append(Vector2.ZERO)
	_shaper_profiles.append(PackedFloat32Array())
	var a: Vector2 = shaper[0]
	var b: Vector2 = shaper[1]
	var reach := Vector2.ONE * (float(shaper[2]) + BANK_REACH)
	var lo := Vector2i(((a.min(b) - reach) / SHAPE_BIN).floor())
	var hi := Vector2i(((a.max(b) + reach) / SHAPE_BIN).floor())
	for x in range(lo.x, hi.x + 1):
		for y in range(lo.y, hi.y + 1):
			var key := Vector2i(x, y)
			if not _shape_bins.has(key):
				_shape_bins[key] = []
			_shape_bins[key].append(index)


## Distancia más allá de la orilla de la calle más cercana, solo entre las primeras `count` formas
static func _road_beyond(p: Vector2, count: int) -> float:
	var best := INF
	var key := Vector2i((p / SHAPE_BIN).floor())
	for index: int in _shape_bins.get(key, []):
		if index >= count:
			continue
		var shaper: Array = _shapers[index]
		var closest := Geometry2D.get_closest_point_to_segment(p, shaper[0], shaper[1])
		best = minf(best, closest.distance_to(p) - float(shaper[2]))
	return best


## Nivel de la calle más cercana a p; si no hay ninguna cerca, el relieve
static func _road_surface(p: Vector2, count: int) -> float:
	var best := 3.0
	var level := _flat_y(p.x, p.y)
	var key := Vector2i((p / SHAPE_BIN).floor())
	for index: int in _shape_bins.get(key, []):
		if index >= count:
			continue
		var shaper: Array = _shapers[index]
		var closest := Geometry2D.get_closest_point_to_segment(p, shaper[0], shaper[1])
		var beyond := closest.distance_to(p) - float(shaper[2])
		if beyond < best:
			best = beyond
			level = _shaper_level(shaper, closest, index)
	return level


## Relieve natural con las explanadas de los barrios ya aplanadas
static func _flat_y(x: float, z: float) -> float:
	var height := _natural_y(x, z)
	var pads: Array = _pads_by_row.get(floori(z / PITCH), [])
	for pad: Array in pads:
		var center: Vector2 = pad[0]
		var half: Vector2 = pad[1]
		var margin: float = pad[2]
		if absf(x - center.x) - half.x >= margin:
			continue
		var gap := _pad_gap(x, z, center, half)
		if gap < margin:
			height = lerpf(float(pad[4]), height, smoothstep(0.0, margin, gap))
	return height


## Nivel del relieve con las explanadas, antes de cortar calles y el dren
static func level_y(x: float, z: float) -> float:
	return _flat_y(x, z)


static var _border_cache := 456.0


static func _natural_y(x: float, z: float) -> float:
	var out := maxf(absf(x), absf(z)) - _border_cache
	if out > 0.0:
		var edge := _city_natural(clampf(x, -_border_cache, _border_cache), clampf(z, -_border_cache, _border_cache))
		return Isla.outer_y(x, z, edge)
	return _city_natural(x, z)


static func _city_natural(x: float, z: float) -> float:
	var west := smoothstep(2.0 * PITCH, 6.0 * PITCH, -x)
	# Ensanchar la cumbre del sur para apoyar la cancha sobre una terraza.
	var terrace := 1.0 - smoothstep(32.0, 130.0, absf(z - 260.0))
	var east := smoothstep(48.0 * terrace, 3.0 * PITCH + 48.0 * terrace, x)
	var height := CENTER_HEIGHT + 28.0 * west - CENTER_HEIGHT * east
	height -= 8.0 * smoothstep(6.0 * PITCH, 8.0 * PITCH, -x)
	# La cresta norte arranca justo delante del jugador. El sur sube tras el mercado.
	var ridge := 0.0
	if z < 0.0:
		ridge = 14.0 * (smoothstep(0.0, 2.0 * PITCH, -z) - smoothstep(2.0 * PITCH, 5.0 * PITCH, -z))
	elif z > 2.0 * PITCH:
		var slope := maxf(0.0, absf(z - 260.0) - 30.0) / 126.0
		ridge = 20.0 * (1.0 - smoothstep(0.0, 1.0, slope))
	var coast := smoothstep(PITCH, 6.0 * PITCH, x)
	height += ridge * (1.0 - west) * (1.0 - coast)
	# El Cerro de la Cruz en La Loma y la punta de las Lomas del Mar
	height += _hill(Vector2(x, z), StreetLayouts.PEAK, StreetLayouts.PEAK_RADIUS, StreetLayouts.PEAK_RISE)
	height += _hill(Vector2(x, z), StreetLayouts.POINT, StreetLayouts.POINT_RADIUS, StreetLayouts.POINT_RISE)
	return height


static func _hill(p: Vector2, center: Vector2, radius: float, rise: float) -> float:
	var d := p.distance_to(center)
	if d >= radius:
		return 0.0
	return rise * (1.0 - smoothstep(0.0, radius, d))


## Devuelve el punto con su altura sumada a la del suelo en esa posición.
## Sobre un puente se apoya en la losa.
static func lift(point: Vector3) -> Vector3:
	return Vector3(point.x, point.y + maxf(ground_y(point.x, point.z), deck_y(point.x, point.z)), point.z)


## Centro del helipuerto, en la franja de arena del sur
static func helipad() -> Vector3:
	return Vector3(-PITCH * 2.5, 0.0, half_extent() + 23.0)


## Centro del taller de pintura, al sur de la calle del borde
static func paint_shop() -> Vector3:
	return Vector3(-PITCH * 0.5, 0.0, half_extent() + 8.6)


static func register_ground(parks: Array[Vector2]) -> void:
	_street_limit = half_extent()
	_park_cells.clear()
	for center in parks:
		_park_cells[(center / PITCH).floor()] = true


static func near_loose_ground(point: Vector3) -> bool:
	var p := Vector2(point.x, point.z)
	if Isla.on_crossing(p):
		return false
	if Cardenillo.contains(p):
		return Cardenillo.ground(p) == Ground.GRASS
	if Isla.contains(p) or Volcan.contains(p) or Ensanche.contains(p) or GranPlata.contains(p):
		return StreetPlan.street_distance(p) > StreetPlan.AVENIDA + 0.5
	if maxf(absf(point.x), absf(point.z)) > _street_limit + ASPHALT_HALF - 3.0:
		return true
	return _park_cells.has((p / PITCH).floor()) or StreetPlan.zone(p) != StreetPlan.GRID


static func ground_at(point: Vector3) -> Ground:
	var position := Vector2(point.x, point.z)
	if Isla.on_crossing(position):
		return Ground.PAVEMENT
	var zone := StreetPlan.zone(position)
	if zone == Cardenillo.ZONE:
		return Cardenillo.ground(position)
	if Ensanche.contains(position):
		return Ensanche.ground(position)
	if zone != StreetPlan.GRID:
		if StreetPlan.street_distance(position) <= 9.0:
			return Ground.PAVEMENT
		if zone == Volcan.ZONE:
			return Volcan.ground(position)
		if GranPlata.AREAS.has(zone):
			return GranPlata.ground(position)
		if zone >= Isla.DISTRITO:
			return Ground.PAVEMENT if zone == Isla.DISTRITO else (Ground.DIRT if zone == Isla.COSTA else Ground.GRASS)
		if zone in [StreetPlan.HILLS, StreetPlan.ARENA, StreetPlan.CERRO, StreetPlan.LOMAS]:
			return Ground.GRASS
		if zone == StreetPlan.POPULAR:
			return Ground.DIRT
		return Ground.DIRT if zone == StreetPlan.COAST else Ground.PAVEMENT
	var cell := (position / PITCH).floor()
	var local := (position - (cell + Vector2.ONE * 0.5) * PITCH).abs()
	if _park_cells.has(cell) and maxf(local.x, local.y) <= LAWN_HALF:
		if maxf(local.x, local.y) <= 2.5:
			return Ground.PAVEMENT
		return Ground.DIRT if minf(local.x, local.y) <= PATH_HALF else Ground.GRASS
	# Las avenidas continúan hasta el borde exterior del mapa
	if maxf(absf(point.x), absf(point.z)) > _street_limit + ASPHALT_HALF:
		var road_x := clampf(roundf(point.x / PITCH) * PITCH, -_street_limit, _street_limit)
		var road_z := clampf(roundf(point.z / PITCH) * PITCH, -_street_limit, _street_limit)
		if minf(absf(point.x - road_x), absf(point.z - road_z)) > ASPHALT_HALF:
			return Ground.DIRT
	return Ground.PAVEMENT


static func on_sidewalk(point: Vector3) -> bool:
	var p := Vector2(point.x, point.z)
	if Isla.on_crossing(p):
		return absf(p.y - Isla.crossing_axis(p)) >= Isla.BRIDGE_HALF - 2.5
	if StreetPlan.zone(p) != StreetPlan.GRID:
		var gap := StreetPlan.street_distance(p)
		return gap > ROAD_HALF and gap <= 9.0
	var limit := half_extent()
	return absf(point.x) < limit and absf(point.z) < limit \
		and absf(point.x - nearest_road(point.x)) >= ROAD_HALF + 0.5 \
		and absf(point.z - nearest_road(point.z)) >= ROAD_HALF + 0.5


## Se guarda el nodo: los hilos que calculan el relieve no pueden buscarlo en el árbol
static var _ajustes: Node

static func _settings() -> Node:
	if _ajustes == null:
		_ajustes = (Engine.get_main_loop() as SceneTree).root.get_node("Ajustes")
	return _ajustes


static func blocks_per_side() -> int:
	var count := clampi(int(_settings().entero("mapa", "manzanas_por_lado")), 2, 16)
	if count % 2 == 1:
		count += 1
	return count


static func half_extent() -> float:
	return float(blocks_per_side()) * 0.5 * PITCH


static func border() -> float:
	return half_extent() + 40.0


static func roads() -> Array[float]:
	var result: Array[float] = []
	var count := blocks_per_side()
	for index in range(count + 1):
		result.append((float(index) - float(count) * 0.5) * PITCH)
	return result


static func block_centers() -> Array[Vector2]:
	var result: Array[Vector2] = []
	var lines := roads()
	for ix in range(lines.size() - 1):
		for iz in range(lines.size() - 1):
			var center := Vector2(lines[ix] + PITCH * 0.5, lines[iz] + PITCH * 0.5)
			if StreetPlan.zone(center) == StreetPlan.GRID:
				result.append(center)
	return result


## Manzanas que ocupa un lugar emblemático en vez de casas: el zócalo frente a la
## parroquia, con el mercado municipal a un costado, como en el centro de cualquier puerto
const SPECIAL := {
	StreetLayouts.MALL: "galerias",
	StreetLayouts.GARAGE: "estacionamiento",
	Vector2(-26.0, 26.0): "zocalo",
	Vector2(-78.0, 26.0): "parroquia",
	Vector2(-26.0, 78.0): "mercado",
}


static func special_kind(center: Vector2) -> String:
	if StreetLayouts.SIGHTS.has(center.round()):
		return "landmark"
	return SPECIAL.get(center.round(), "")


static func is_park(center: Vector2) -> bool:
	if center.length() < 40.0 or special_kind(center) != "":
		return false
	var settings := _settings()
	var generator := RandomNumberGenerator.new()
	generator.seed = hash([roundi(center.x), roundi(center.y), int(settings.entero("mapa", "semilla"))])
	return generator.randf() < float(settings.num("mapa", "porcentaje_parques"))


static func nearest_road(value: float) -> float:
	var limit := half_extent()
	return clampf(roundf(value / PITCH) * PITCH, -limit, limit)


## Siguiente punto hacia el objetivo siguiendo las calles
static func pursuit_waypoint(from: Vector3, to: Vector3) -> Vector3:
	var next := StreetPlan.waypoint(Vector2(from.x, from.z), Vector2(to.x, to.z))
	return Vector3(next.x, from.y, next.y)


## Lleva un punto a la calle más cercana
static func snap_to_road(point: Vector3) -> Dictionary:
	var p := Vector2(point.x, point.z)
	if Isla.on_crossing(p, 2.0):
		return {"position": lift(Vector3(p.x, 0.05, Isla.crossing_axis(p))), "vertical": false}
	if StreetPlan.zone(p) != StreetPlan.GRID:
		var best := INF
		var result := {}
		for index in StreetPlan.segments.size():
			if not StreetPlan.is_lane(index):
				continue
			var edge := StreetPlan.segments[index]
			var a := Vector2(edge.x, edge.y)
			var b := Vector2(edge.z, edge.w)
			var at := Geometry2D.get_closest_point_to_segment(p, a, b)
			var distance := p.distance_squared_to(at)
			if distance < best:
				best = distance
				result = {"position": lift(Vector3(at.x, 0.05, at.y)), "vertical": absf(a.y - b.y) > absf(a.x - b.x)}
		return result
	var rx := nearest_road(point.x)
	var rz := nearest_road(point.z)
	var limit := half_extent()
	if absf(point.x - rx) < absf(point.z - rz):
		return {"position": lift(Vector3(rx, 0.05, clampf(point.z, -limit, limit))), "vertical": true}
	return {"position": lift(Vector3(clampf(point.x, -limit, limit), 0.05, rz)), "vertical": false}


static func loop_route(center: Vector2) -> PackedVector3Array:
	var lo := center - Vector2.ONE * CityGrid.PITCH * 0.5
	var hi := center + Vector2.ONE * CityGrid.PITCH * 0.5
	var route := PackedVector3Array([
		Vector3(lo.x + 8.0, 0.05, lo.y + 2.7), Vector3(hi.x - 8.0, 0.05, lo.y + 2.7),
		Vector3(hi.x - 2.7, 0.05, lo.y + 8.0), Vector3(hi.x - 2.7, 0.05, hi.y - 8.0),
		Vector3(hi.x - 8.0, 0.05, hi.y - 2.7), Vector3(lo.x + 8.0, 0.05, hi.y - 2.7),
		Vector3(lo.x + 2.7, 0.05, hi.y - 8.0), Vector3(lo.x + 2.7, 0.05, lo.y + 8.0),
	])
	for index in route.size():
		route[index] = lift(route[index])
	return route


# Nombre del barrio para el HUD. El mar queda al este y los cerros al oeste
static func district(point: Vector3) -> String:
	var islet := Cardenillo.district(Vector2(point.x, point.z))
	if islet != "":
		return islet
	var nueva := Ensanche.district(Vector2(point.x, point.z))
	if nueva != "":
		return nueva
	var sea := Isla.district(Vector2(point.x, point.z))
	if sea != "":
		return sea
	var volcano := Volcan.district(Vector2(point.x, point.z))
	if volcano != "":
		return volcano
	var area := StreetPlan.zone(Vector2(point.x, point.z), -1.0)
	if area != StreetPlan.GRID:
		return StreetPlan.area_name(area)
	var limit := half_extent()
	var third := limit / 3.0
	if point.x > third * 1.2:
		return "EL MALECÓN"
	if point.x < -third * 1.2:
		return "LA LOMA"
	if point.z < -third:
		return "LA ADUANA"
	if point.z > third:
		return "BARRIO COBRE"
	return "CENTRO"
