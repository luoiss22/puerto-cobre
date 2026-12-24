class_name StreetPlan
extends RefCounted

## Coordenadas del plano en metros (X, Z). Los límites de cada zona siguen
## siendo avenidas que conectan la red local con las cuadras vecinas.
enum { GRID, ROTONDA, PORT, HILLS, COAST, ARENA, HISTORICO, CERRO, POPULAR, FABRIL, LOMAS }
const AREAS := {
	ROTONDA: Rect2(-104, -104, 104, 104),
	PORT: Rect2(-104, -312, 208, 208),
	HILLS: Rect2(-364, -104, 208, 208),
	COAST: Rect2(208, -156, 208, 312),
	ARENA: Rect2(-104, 156, 208, 208),
	HISTORICO: Rect2(52, -104, 156, 156),
	CERRO: Rect2(-416, -364, 260, 260),
	POPULAR: Rect2(-364, 104, 260, 260),
	FABRIL: Rect2(104, -416, 312, 260),
	LOMAS: Rect2(208, 156, 208, 260),
}
const NAMES := ["", "GLORIETA DEL SOL", "PATIOS DE ADUANA", "LAS CURVAS", "BAHÍA ESMERALDA", "ESTADIO COBRE",
	"CENTRO HISTÓRICO", "LA LOMA", "BARRIO COBRE", "ZONA FABRIL", "LOMAS DEL MAR"]
const MAP_COLORS := ["", "725842", "4a4945", "405f43", "34777a", "415e56", "7a5a44", "52603e", "7a4a3e", "4b4a52", "3e6a5a"]
const BIN := 26.0
## Medias anchuras de calzada. Las avenidas conservan los 7 m de la cuadrícula.
const AVENIDA := 7.0
const CALLE := 5.0
const ANGOSTA := 4.2
const CALLEJON := 3.2
## Banderas de cada tramo
const GRID_EDGE := 1
const DECK := 2
const SUNKEN := 4
## Calle bajo un cerro: el relieve de arriba no se corta para ella
const TUNEL := 8
## Pendiente máxima de las calles con rasante propia
const GRADE := 0.15
static var active: Array[int] = []
static var segments: Array[Vector4] = []
static var half_widths := PackedFloat32Array()
static var flags := PackedByteArray()
## Nivel de la calzada en cada extremo de los tramos con pendiente fija; NAN si sigue el relieve
static var levels := PackedVector2Array()
## Nivel de los nodos de las calles con pendiente fija, para que las que salen de ahí empalmen
static var node_levels := {}
## Recorridos cerrados del tráfico. Solo usan calles con dos carriles.
static var loops: Array[PackedVector2Array] = []
## Recorridos de peatones a lo largo de las banquetas de cada barrio
static var walks: Array[PackedVector2Array] = []
## Escalinatas para ir a pie entre dos calles: [desde, hasta, ancho]
static var stairs: Array[Array] = []
## Puentes: [desde, hasta, media anchura]. El suelo de abajo sigue a CityGrid.ground_y
static var decks: Array[Array] = []
static var _taps: Array[Vector2] = []
static var _bins := {}
static var _graph := AStar2D.new()
static var _ids := {}
static var _radar_cell := Vector2i(999, 999)
static var _radar_edges: Array[Vector4] = []


static func build(lines: Array[float]) -> void:
	_radar_cell = Vector2i(999, 999)
	active.clear()
	segments.clear()
	half_widths.clear()
	flags.clear()
	levels.clear()
	node_levels.clear()
	loops.clear()
	walks.clear()
	stairs.clear()
	decks.clear()
	CityGrid._deck_count = -1
	_taps.clear()
	_bins.clear()
	_graph.clear()
	_ids.clear()
	var limit: float = lines[-1]
	for id: int in AREAS:
		var rect: Rect2 = AREAS[id]
		if rect.position.x >= -limit and rect.position.y >= -limit and rect.end.x <= limit and rect.end.y <= limit:
			active.append(id)
	# Los barrios nuevos se trazan antes que la cuadrícula para que sus calles
	# partan los tramos del borde en el punto exacto donde llegan.
	StreetLayouts.build(active)
	for i in lines.size():
		for j in lines.size():
			var a := Vector2(lines[i], lines[j])
			if i > 0:
				_grid_edge(a, Vector2(lines[i - 1], lines[j]))
			if j > 0:
				_grid_edge(a, Vector2(lines[i], lines[j - 1]))
	for id in active:
		match id:
			ROTONDA:
				var ring := _ellipse(Vector2(-52, -52), Vector2(26, 26))
				_link([Vector2.ZERO, ring[4]])
				_link([Vector2(-104, -104), ring[20]])
				_link([Vector2(0, -52), ring[0]])
				_link([Vector2(-52, 0), ring[8]])
				_link([Vector2(-104, -52), ring[16]])
				_link([Vector2(-52, -104), ring[24]])
			PORT:
				_link([Vector2(-104, -104), Vector2(-52, -156), Vector2(0, -208), Vector2(52, -260), Vector2(104, -312)])
				_link([Vector2(-104, -208), Vector2(0, -208), Vector2(104, -208)])
				_link([Vector2(0, -104), Vector2(0, -135), Vector2(-12, -150), Vector2(-52, -156), Vector2(-104, -156)])
				_link([Vector2(0, -312), Vector2(0, -282), Vector2(12, -267), Vector2(52, -260), Vector2(104, -260)])
				loops.append(PackedVector2Array([Vector2(-104,-156),Vector2(-52,-156),Vector2(0,-208),
					Vector2(52,-260),Vector2(104,-260),Vector2(104,-208),Vector2(0,-208),Vector2(-104,-208)]))
				_link([Vector2(-52, -312), Vector2(-52, -260), Vector2(0, -208), Vector2(52, -156), Vector2(104, -156)])
			HILLS:
				var bends := [Vector2(-156, 0), Vector2(-180, 0), Vector2(-195, -8), Vector2(-204, -29),
					Vector2(-212, -52), Vector2(-224, -65), Vector2(-240, -68), Vector2(-253, -61),
					Vector2(-260, -46), Vector2(-258, -24), Vector2(-245, 9), Vector2(-239, 32),
					Vector2(-245, 49), Vector2(-260, 58), Vector2(-278, 56), Vector2(-291, 43),
					Vector2(-302, 12), Vector2(-312, 0), Vector2(-332, -5), Vector2(-364, 0)]
				_link(bends)
				loops.append(PackedVector2Array(bends + [Vector2(-364, -98), Vector2(-358, -104), Vector2(-162, -104), Vector2(-156, -98)]))
				_link([Vector2(-208, -104), Vector2(-212, -52), Vector2(-156, -52)])
				_link([Vector2(-260, 104), Vector2(-260, 58)])
				_link([Vector2(-312, 0), Vector2(-312, -52), Vector2(-312, -104)])
				_link([Vector2(-364, 52), Vector2(-332, 52), Vector2(-291, 43)])
			COAST:
				var coast := [Vector2(260, -156), Vector2(260, -127), Vector2(273, -108), Vector2(302, -93),
					Vector2(317, -78), Vector2(320, -58), Vector2(310, -39), Vector2(282, -22),
					Vector2(267, 0), Vector2(269, 26), Vector2(284, 46), Vector2(315, 60),
					Vector2(338, 79), Vector2(359, 111), Vector2(364, 130), Vector2(364, 156)]
				_link(coast)
				loops.append(PackedVector2Array(coast + [Vector2(214,156), Vector2(208,150), Vector2(208,-150), Vector2(214,-156)]))
				_link([Vector2(208, 0), Vector2(267, 0)])
				_link([Vector2(208, -104), Vector2(273, -108)])
				_link([Vector2(208, 104), Vector2(267, 104), Vector2(315, 60)])
				_link([Vector2(320, -58), Vector2(364, -58), Vector2(416, -52)])
				_link([Vector2(364, -156), Vector2(364, -58)])
				_link([Vector2(359, 111), Vector2(416, 104)])
			ARENA:
				var oval := _ellipse(Vector2(0, 260), Vector2(86, 72))
				# Las entradas suben con pendiente pareja del cruce al anillo, en vez de
				# copiar la rampa de la explanada (ver CityGrid._shape_weight)
				var level := func(at: Vector2) -> float: return CityGrid.level_y(at.x, at.y)
				link_graded([Vector2(-104, 260), oval[16]], AVENIDA, level)
				link_graded([Vector2(104, 260), oval[0]], AVENIDA, level)
				link_graded([Vector2(0, 156), oval[24]], AVENIDA, level)
				# La entrada sur da una curva hasta el lado suroeste del anillo: con 50 m
				# de largo la subida desde la calle del borde queda bajo 20 %
				link_graded([Vector2(0, 364), Vector2(-10, 349), oval[10]], AVENIDA, level)
				link_graded([Vector2(104, 156), oval[28]], AVENIDA, level)
				link_graded([Vector2(-104, 364), oval[12]], AVENIDA, level)


static func zone(p: Vector2, inset := 0.0) -> int:
	for id in active:
		var rect := area(id)
		if p.x > rect.position.x + inset and p.x < rect.end.x - inset and p.y > rect.position.y + inset and p.y < rect.end.y - inset:
			return id
	return GRID


## Rectángulo de un barrio de la ciudad o de la isla
static func area(id: int) -> Rect2:
	if id == Volcan.ZONE:
		return Volcan.AREA
	if id == Cardenillo.ZONE:
		return Cardenillo.AREA
	if Ensanche.AREAS.has(id):
		return Ensanche.AREAS[id]
	if GranPlata.AREAS.has(id):
		return GranPlata.AREAS[id]
	return AREAS[id] if AREAS.has(id) else Isla.AREAS.get(id, Rect2())


static func area_name(id: int) -> String:
	if id == Volcan.ZONE:
		return Volcan.NAME
	if id == Cardenillo.ZONE:
		return Cardenillo.NAME
	if Ensanche.AREAS.has(id):
		return "TIERRA DEL PONIENTE" if id == Ensanche.PONIENTE else "LA CAÑADA"
	if GranPlata.AREAS.has(id):
		return GranPlata.NAMES[id]
	return NAMES[id] if id < NAMES.size() else String(Isla.NAMES.get(id, ""))


static func area_color(id: int) -> Color:
	if id == Volcan.ZONE:
		return Color(Volcan.MAP_COLOR)
	if id == Cardenillo.ZONE:
		return Color(Cardenillo.MAP_COLOR)
	if Ensanche.AREAS.has(id):
		return Color(Ensanche.MAP_COLOR)
	if GranPlata.AREAS.has(id):
		return Color(GranPlata.MAP_COLOR)
	return Color(MAP_COLORS[id] if id < MAP_COLORS.size() else String(Isla.MAP_COLORS.get(id, "555555")))


static func _grid_edge(a: Vector2, b: Vector2) -> void:
	if zone((a + b) * 0.5) != GRID:
		return
	# Partir el tramo donde llega una calle de un barrio vecino
	var cuts: Array[float] = []
	var length := a.distance_to(b)
	for tap in _taps:
		if Geometry2D.get_closest_point_to_segment(tap, a, b).distance_squared_to(tap) < 0.0001:
			var t := a.distance_to(tap) / length
			if t > 0.001 and t < 0.999:
				cuts.append(t)
	cuts.sort()
	var from := a
	for t in cuts:
		var at := a.lerp(b, t)
		_edge(from, at, AVENIDA, GRID_EDGE)
		from = at
	_edge(from, b, AVENIDA, GRID_EDGE)


## Las calles de los barrios que tocan una avenida del borde quedan conectadas
static func tap(p: Vector2) -> void:
	if not _taps.has(p):
		_taps.append(p)


static func _ellipse(center: Vector2, radii: Vector2) -> PackedVector2Array:
	var ring := PackedVector2Array()
	for i in 32:
		ring.append(center + Vector2.from_angle(TAU * i / 32.0) * radii)
		if i > 0:
			_edge(ring[i - 1], ring[i])
	_edge(ring[31], ring[0])
	loops.append(ring)
	return ring


static func _link(points: Array, half_width := AVENIDA, flag := 0) -> void:
	for i in range(1, points.size()):
		_edge(points[i - 1], points[i], half_width, flag)


static func link(points: Array, half_width := CALLE, flag := 0) -> void:
	_link(points, half_width, flag)


## Calle con pendiente pareja de un extremo al otro: la calzada corta la ladera o
## va en terraplén en vez de copiar las subidas y bajadas del cerro. Los extremos
## toman el nivel de una calle graduada que ya pase por ahí, o el del relieve.
static func link_graded(points: Array, half_width: float, natural: Callable, flag := 0) -> void:
	var first: Vector2 = points[0]
	var last: Vector2 = points[-1]
	var count := points.size()
	# Distancia recorrida hasta cada vértice
	var walked := PackedFloat32Array([0.0])
	for i in range(1, count):
		walked.append(walked[i - 1] + (points[i - 1] as Vector2).distance_to(points[i]))
	var total := walked[count - 1]
	var h0: float = node_levels.get(first, natural.call(first))
	var h1: float = node_levels.get(last, natural.call(last))
	# La rasante sigue al relieve suavizado y nunca pasa de GRADE; si los
	# extremos piden más que eso, queda una pendiente uniforme entre ellos.
	var level := PackedFloat32Array()
	for i in count:
		level.append(node_levels.get(points[i], natural.call(points[i])))
	level[0] = h0
	level[count - 1] = h1
	if absf(h1 - h0) <= GRADE * total:
		for _pass in 3:
			for i in range(1, count - 1):
				if node_levels.has(points[i]):
					continue
				level[i] = (level[i - 1] + level[i] * 2.0 + level[i + 1]) * 0.25
		for i in range(1, count - 1):
			level[i] = clampf(level[i], level[i - 1] - GRADE * (walked[i] - walked[i - 1]), level[i - 1] + GRADE * (walked[i] - walked[i - 1]))
		for i in range(count - 2, 0, -1):
			level[i] = clampf(level[i], level[i + 1] - GRADE * (walked[i + 1] - walked[i]), level[i + 1] + GRADE * (walked[i + 1] - walked[i]))
	else:
		for i in range(1, count - 1):
			level[i] = lerpf(h0, h1, walked[i] / total)
	node_levels[first] = h0
	for i in range(1, count):
		var a: Vector2 = points[i - 1]
		var b: Vector2 = points[i]
		var before := segments.size()
		_edge(a, b, half_width, flag)
		if segments.size() > before:
			levels[before] = Vector2(level[i - 1], level[i])
		if not node_levels.has(b):
			node_levels[b] = level[i]


## Nivel de la calzada en un punto de un tramo graduado
static func graded_level(index: int, at: Vector2) -> float:
	var ends := levels[index]
	var edge := segments[index]
	var a := Vector2(edge.x, edge.y)
	var b := Vector2(edge.z, edge.w)
	var t := clampf(a.distance_to(at) / maxf(0.001, a.distance_to(b)), 0.0, 1.0)
	return lerpf(ends.x, ends.y, t)


static func _node(p: Vector2) -> int:
	if not _ids.has(p):
		var id := _ids.size()
		_ids[p] = id
		_graph.add_point(id, p)
	return _ids[p]


static func _edge(a: Vector2, b: Vector2, half_width := AVENIDA, flag := 0) -> void:
	if a.is_equal_approx(b):
		return
	_graph.connect_points(_node(a), _node(b))
	var index := segments.size()
	segments.append(Vector4(a.x, a.y, b.x, b.y))
	half_widths.append(half_width)
	flags.append(flag)
	levels.append(Vector2(NAN, NAN))
	var reach := Vector2.ONE * (half_width + 9.0)
	var lo := Vector2i(((a.min(b) - reach) / BIN).floor())
	var hi := Vector2i(((a.max(b) + reach) / BIN).floor())
	for x in range(lo.x, hi.x + 1):
		for y in range(lo.y, hi.y + 1):
			var key := Vector2i(x, y)
			if not _bins.has(key):
				_bins[key] = []
			_bins[key].append(index)


## Distancia en "metros de avenida": 7 es el borde de cualquier calzada y de
## ahí en adelante cuentan los metros reales, así la banqueta mide lo mismo en
## un callejón que en una avenida. Solo se necesita precisión hasta la acera.
static func street_distance(p: Vector2) -> float:
	var best := 16.0
	var key := Vector2i((p / BIN).floor())
	if _bins.has(key):
		for index: int in _bins[key]:
			var edge := segments[index]
			var closest := Geometry2D.get_closest_point_to_segment(p, Vector2(edge.x, edge.y), Vector2(edge.z, edge.w))
			var real := closest.distance_to(p)
			var half := half_widths[index]
			best = minf(best, real * AVENIDA / half if real <= half else AVENIDA + real - half)
	return best


## Tramo más cercano entre los de los barrios: [índice, distancia real, punto]. -1 si no hay
static func nearest_street(p: Vector2, reach := 16.0, skip_flags := GRID_EDGE) -> Array:
	var best := reach
	var found := -1
	var point := p
	var key := Vector2i((p / BIN).floor())
	if _bins.has(key):
		for index: int in _bins[key]:
			if flags[index] & skip_flags:
				continue
			var edge := segments[index]
			var closest := Geometry2D.get_closest_point_to_segment(p, Vector2(edge.x, edge.y), Vector2(edge.z, edge.w))
			var real := closest.distance_to(p) - half_widths[index]
			if real < best:
				best = real
				found = index
				point = closest
	return [found, best, point]


static func waypoint(a: Vector2, b: Vector2) -> Vector2:
	var start := _graph.get_closest_point(a)
	var end := _graph.get_closest_point(b)
	if start == end:
		return b
	var path := _graph.get_point_path(start, end)
	for i in range(1, path.size()):
		var v := path[i] - path[i - 1]
		var t := clampf((a - path[i - 1]).dot(v) / v.length_squared(), 0.0, 1.0)
		if i == 1 and a.distance_to(path[0] + v * t) > 11.0:
			return path[0]
		if a.distance_to(path[i]) > 9.0:
			return path[i]
	return b


## El radar reutiliza los tramos cercanos mientras siga en el mismo sector.
static func nearby(center: Vector2, radius: float) -> Array[Vector4]:
	_refresh_radar(center, radius)
	return _radar_edges


## Media anchura de cada tramo devuelto por nearby(), en el mismo orden
static func nearby_widths(center: Vector2, radius: float) -> PackedFloat32Array:
	_refresh_radar(center, radius)
	return _radar_widths


static var _radar_widths := PackedFloat32Array()


static func _refresh_radar(center: Vector2, radius: float) -> void:
	var cell := Vector2i((center / BIN).floor())
	if cell != _radar_cell:
		_radar_cell = cell
		_radar_edges.clear()
		_radar_widths.clear()
		var rect := Rect2(Vector2(cell) * BIN, Vector2.ONE * BIN).grow(radius + 8.0)
		for index in segments.size():
			var edge := segments[index]
			if rect.intersects(Rect2(Vector2(edge.x, edge.y), Vector2.ZERO).expand(Vector2(edge.z, edge.w)), true):
				_radar_edges.append(edge)
				_radar_widths.append(half_widths[index])


## Un tramo con dos carriles por el que pueden pasar el tráfico y los objetos de las misiones
static func is_lane(index: int) -> bool:
	return half_widths[index] >= CALLE and (flags[index] & (DECK | SUNKEN)) == 0
