class_name StreetPlan
extends RefCounted

## Coordenadas del plano en metros (X, Z). Los límites de cada zona siguen
## siendo avenidas que conectan la red local con las cuadras vecinas.
enum { GRID, ROTONDA, PORT, HILLS, COAST, ARENA }
const AREAS := {
	ROTONDA: Rect2(-104, -104, 104, 104),
	PORT: Rect2(-104, -312, 208, 208),
	HILLS: Rect2(-364, -104, 208, 208),
	COAST: Rect2(208, -156, 208, 312),
	ARENA: Rect2(-104, 156, 208, 208),
}
const NAMES := ["", "GLORIETA DEL SOL", "PATIOS DE ADUANA", "LAS CURVAS", "BAHÍA ESMERALDA", "ESTADIO COBRE"]
const MAP_COLORS := ["", "725842", "4a4945", "405f43", "34777a", "415e56"]
const BIN := 26.0
static var active: Array[int] = []
static var segments: Array[Vector4] = []
static var loops: Array[PackedVector2Array] = []
static var _bins := {}
static var _graph := AStar2D.new()
static var _ids := {}
static var _radar_cell := Vector2i(999, 999)
static var _radar_edges: Array[Vector4] = []


static func build(lines: Array[float]) -> void:
	_radar_cell = Vector2i(999, 999)
	active.clear()
	segments.clear()
	loops.clear()
	_bins.clear()
	_graph.clear()
	_ids.clear()
	var limit: float = lines[-1]
	for id: int in AREAS:
		var rect: Rect2 = AREAS[id]
		if rect.position.x >= -limit and rect.position.y >= -limit and rect.end.x <= limit and rect.end.y <= limit:
			active.append(id)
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
				var oval := _ellipse(Vector2(0, 260), Vector2(78, 62))
				_link([Vector2(-104, 260), oval[16]])
				_link([Vector2(104, 260), oval[0]])
				_link([Vector2(0, 156), oval[24]])
				_link([Vector2(0, 364), oval[8]])
				_link([Vector2(104, 156), oval[28]])
				_link([Vector2(-104, 364), oval[12]])


static func zone(p: Vector2, inset := 0.0) -> int:
	for id in active:
		var rect: Rect2 = AREAS[id]
		if p.x > rect.position.x + inset and p.x < rect.end.x - inset and p.y > rect.position.y + inset and p.y < rect.end.y - inset:
			return id
	return GRID


static func _grid_edge(a: Vector2, b: Vector2) -> void:
	if zone((a + b) * 0.5) == GRID:
		_edge(a, b)


static func _ellipse(center: Vector2, radii: Vector2) -> PackedVector2Array:
	var ring := PackedVector2Array()
	for i in 32:
		ring.append(center + Vector2.from_angle(TAU * i / 32.0) * radii)
		if i > 0:
			_edge(ring[i - 1], ring[i])
	_edge(ring[31], ring[0])
	loops.append(ring)
	return ring


static func _link(points: Array) -> void:
	for i in range(1, points.size()):
		_edge(points[i - 1], points[i])


static func _node(p: Vector2) -> int:
	if not _ids.has(p):
		var id := _ids.size()
		_ids[p] = id
		_graph.add_point(id, p)
	return _ids[p]


static func _edge(a: Vector2, b: Vector2) -> void:
	_graph.connect_points(_node(a), _node(b))
	var index := segments.size()
	segments.append(Vector4(a.x, a.y, b.x, b.y))
	var lo := Vector2i(((a.min(b) - Vector2.ONE * 16.0) / BIN).floor())
	var hi := Vector2i(((a.max(b) + Vector2.ONE * 16.0) / BIN).floor())
	for x in range(lo.x, hi.x + 1):
		for y in range(lo.y, hi.y + 1):
			var key := Vector2i(x, y)
			if not _bins.has(key):
				_bins[key] = []
			_bins[key].append(index)


## Solo se necesita precisión hasta el borde de la acera.
static func street_distance(p: Vector2) -> float:
	var best := 16.0 * 16.0
	var key := Vector2i((p / BIN).floor())
	if _bins.has(key):
		for index: int in _bins[key]:
			var edge := segments[index]
			var closest := Geometry2D.get_closest_point_to_segment(p, Vector2(edge.x, edge.y), Vector2(edge.z, edge.w))
			best = minf(best, closest.distance_squared_to(p))
	return sqrt(best)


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
	var cell := Vector2i((center / BIN).floor())
	if cell != _radar_cell:
		_radar_cell = cell
		_radar_edges.clear()
		var rect := Rect2(Vector2(cell) * BIN, Vector2.ONE * BIN).grow(radius + 8.0)
		for edge in segments:
			if rect.intersects(Rect2(Vector2(edge.x, edge.y), Vector2.ZERO).expand(Vector2(edge.z, edge.w)), true):
				_radar_edges.append(edge)
	return _radar_edges
