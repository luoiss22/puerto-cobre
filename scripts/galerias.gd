extends RefCounted

const LEVEL := 4.2
const HALF := 16.0
const RUN := 15.0
const LANE := 10.8
const WIDTH := 7.4
const CONCRETE := "b6b2a7"
const INK := "183642"
const MINT := "1a948f"
const CORAL := "d95834"
const CREAM := "fff0c6"

var g := GeoBatch.new()
var detail := GeoBatch.new()


func _base(p: Vector2) -> Transform3D:
	return Transform3D(Basis.IDENTITY, CityGrid.lift(Vector3(p.x, CityGrid.SIDEWALK_Y, p.y)))


func _box(at: Transform3D, offset: Vector3, size: Vector3, color: String, solid := false) -> void:
	g.box(size, at.translated_local(offset), g.material(Color(color)), solid)


func _lit() -> String:
	return g.material(Color(CREAM), 0.3, 0.0, 1.0)


func mall(parent: Node3D, connect_garage: bool) -> void:
	var base := _base(StreetLayouts.MALL)
	var glass := g.material(Color("164257"), 0.2, 0.5)
	_box(base, Vector3(0, 6.5, 0), Vector3(31.8, 13.1, 31.8), INK, true)
	_box(base, Vector3(0, 13.25, 0), Vector3(32.8, 0.55, 32.8), CONCRETE, true)
	# Lucernario central, con dos faldones y costillas metálicas.
	for s: float in [-1, 1]:
		var slope := base.translated_local(Vector3(3.4 * s, 14.8, 0)).rotated_local(Vector3.BACK, -s * atan2(2.6, 6.8))
		g.box(Vector3(7.32, 0.24, 22), slope, glass, true)
		for z in range(-11, 12, 2):
			detail.box(Vector3(7.35, 0.34, 0.11), slope.translated_local(Vector3(0, 0, z)), g.material(Color("e7ddd0")))
		_box(base, Vector3(s * 11, 14.2, -6), Vector3(4, 1.5, 7), CONCRETE, true)
		var end := base.translated_local(Vector3(0, 13.5, s * 11))
		var triangle := PackedVector2Array([Vector2(-6.8, 0), Vector2(6.8, 0), Vector2(0, 2.6)])
		g.polygon(PackedVector3Array([end * Vector3(-6.8, 0, 0), end * Vector3(6.8, 0, 0), end * Vector3(0, 2.6, 0)]), triangle, Vector3.BACK * s, glass)
	var shops := ["CINEMAR", "TIENDA SOL", "CASA MAREA", "CAFÉ 78"]
	for i in 4:
		var side := base.rotated_local(Vector3.UP, i * PI * 0.5).translated_local(Vector3(0, 0, 16))
		g.box(Vector3(31.8, 4.4, 0.2), side.translated_local(Vector3(0, 2.2, 0)), glass)
		_box(side, Vector3(0, 4.65, 0.32), Vector3(32.5, 0.55, 1.94), CORAL)
		_box(side, Vector3(0, 8.8, 0), Vector3(31.9, 7.8, 0.26), MINT if i % 2 else "e1cba6")
		for j in range(-7, 8):
			var x := j * 2.05
			detail.box(Vector3(0.13, 4.5, 0.24), side.translated_local(Vector3(x, 2.2, 0.12)), g.material(Color(CONCRETE)))
			if absi(j) > 5:
				_box(side, Vector3(x, 8.9, 0.32), Vector3(0.65, 7.8, 0.68), CORAL)
		_box(side, Vector3(0, 9.4, 0.28), Vector3(22.8, 4.6, 0.45), INK)
		g.text("GALERÍAS" if i % 2 == 0 else shops[i], 2.6, 0.1, side.translated_local(Vector3(0, 9.65, 0.58)), _lit())
		if i % 2 == 0:
			g.text("C O B R E", 0.86, 0.07, side.translated_local(Vector3(0, 7.9, 0.58)), _lit())
		detail.text(shops[i], 0.85, 0.04, side.translated_local(Vector3(0, 3.55, 0.18)), _lit())
		g.box(Vector3(31.9, 0.2, 0.22), side.translated_local(Vector3(0, 12.55, 0.24)), _lit())
	if connect_garage:
		_bridge(base, _base(StreetLayouts.GARAGE))
	g.commit(parent, 460.0, false)
	detail.commit(parent, 130.0, false)


func _bridge(mall_base: Transform3D, garage_base: Transform3D) -> void:
	var a := mall_base * Vector3(16.45, LEVEL * 2, 10.8)
	var b := garage_base * Vector3(-HALF, LEVEL * 2, 10.8)
	var length := a.distance_to(b)
	var span := Transform3D(Basis(Vector3.BACK, atan2(b.y - a.y, b.x - a.x)), (a + b) * 0.5)
	_box(span, Vector3(0, -0.28, 0), Vector3(length + 0.06, 0.56, 4), INK, true)
	_box(span, Vector3(0, 3.2, 0), Vector3(length, 0.26, 4.3), CORAL, true)
	for s: float in [-1, 1]:
		_box(span, Vector3(0, 0.56, s * 1.9), Vector3(length, 1.12, 0.16), MINT, true)
		g.box(Vector3(length, 0.11, 0.22), span.translated_local(Vector3(0, 1.15, s * 1.9)), _lit())
		for i in 9:
			_box(span, Vector3((i / 8.0 - 0.5) * length, 2, s * 1.9), Vector3(0.12, 2.1, 0.12), INK)
	# Puerta de llegada en la fachada oriente.
	_box(Transform3D(Basis.IDENTITY, a), Vector3(0.19, 1.42, 0), Vector3(0.26, 2.86, 3.5), INK, true)


func garage(parent: Node3D) -> void:
	var base := _base(StreetLayouts.GARAGE)
	for floor_index in 3:
		var deck := base.translated_local(Vector3.UP * (floor_index * LEVEL))
		if floor_index > 0:
			var side := -1.0 if floor_index == 1 else 1.0
			_slab(deck, side * LANE)
			_ramp(deck.translated_local(Vector3.DOWN * LEVEL), side)
		_edges(deck, floor_index)
		_markings(deck, floor_index)
		if floor_index == 2:
			continue
		for x: float in [-15.5, 15.5]:
			for z: float in [-15.5, -6.9, 6.9, 15.5]:
				_box(deck, Vector3(x, LEVEL / 2, z), Vector3(0.62, LEVEL, 0.62), CONCRETE, true)
				_box(deck, Vector3(x, 1.25, z), Vector3(0.68, 0.55, 0.68), CORAL)
		for x: float in [-6.2, 6.2]:
			for z: float in [-6.8, 6.8]:
				_box(deck, Vector3(x, LEVEL / 2, z), Vector3(0.55, LEVEL, 0.55), INK, true)
				detail.box(Vector3(0.18, 0.07, 5), deck.translated_local(Vector3(x, LEVEL - 0.41, z)), _lit())
	for s: float in [-1, 1]:
		var front := base.rotated_local(Vector3.UP, 0.0 if s > 0 else PI).translated_local(Vector3(0, 0, HALF))
		_box(front, Vector3(0, 6.1, 0), Vector3(9.6, 3.2, 0.4), INK)
		g.text("P   GALERÍAS", 1.12, 0.05, front.translated_local(Vector3(0, 6.1, 0.26)), _lit())
		_box(front, Vector3(LANE, 3.65, 0), Vector3(7.3, 1.05, 0.48), INK)
		g.text("ACCESO", 0.78, 0.05, front.translated_local(Vector3(LANE, 3.65, 0.32)), _lit())
	g.commit(parent, 435, false)
	detail.commit(parent, 145, false)


## En cada losa queda libre toda la huella de la rampa que llega a ese nivel.
func _slab(deck: Transform3D, x: float) -> void:
	for s: float in [-1, 1]:
		var edge := x + s * WIDTH * 0.5
		var w := absf(s * HALF - edge)
		_box(deck, Vector3(edge + s * w * 0.5, -0.16, 0), Vector3(w, 0.32, 32), CONCRETE, true)
		var depth := HALF - RUN * 0.5
		_box(deck, Vector3(x, -0.16, s * (HALF - depth * 0.5)), Vector3(WIDTH, 0.32, depth), CONCRETE, true)


func _ramp(deck: Transform3D, side: float) -> void:
	var start := deck.translated_local(Vector3(side * LANE, 0, side * RUN / 2))
	if side > 0:
		start = start.rotated_local(Vector3.UP, PI)
	_box(start, Vector3(0, LEVEL + 0.44, -0.08), Vector3(WIDTH, 0.88, 0.16), MINT, true)
	var span := Vector2(RUN, LEVEL).length()
	var slope := start.rotated_local(Vector3.RIGHT, -atan2(LEVEL, RUN)).translated_local(Vector3.BACK * span * 0.5)
	_box(slope, Vector3(0, -0.15, 0), Vector3(WIDTH, 0.3, span + 0.04), "595e5c", true)
	for s: float in [-1, 1]:
		_box(slope, Vector3(s * 3.52, 0.42, 0), Vector3(0.28, 0.84, span), INK, true)
		_box(slope, Vector3(s * 3.52, 0.86, 0), Vector3(0.31, 0.08, span), "ffc453")
		_box(deck, Vector3(side * LANE + s * 3.58, LEVEL + 0.44, 0), Vector3(0.24, 0.88, RUN), MINT, true)
		for z: float in [-4.5, 0, 4.5]:
			var stripe := slope.translated_local(Vector3(s * 0.64, 0.02, z)).rotated_local(Vector3.UP, s * 0.58)
			detail.box(Vector3(1.68, 0.035, 0.24), stripe, g.material(Color("ffe594")))


func _edges(deck: Transform3D, level: int) -> void:
	for i in 4:
		var edge := deck.rotated_local(Vector3.UP, i * PI * 0.5).translated_local(Vector3(0, 0, HALF))
		if level == 0 and i % 2 == 0:
			# Los dos frentes quedan abiertos para entrar y salir en coche.
			continue
		var tone: String = [CORAL, MINT, INK][level]
		if level == 2 and i == 3:
			_box(edge, Vector3(-3.6, 0.48, 0), Vector3(24.8, 0.96, 0.34), tone, true)
			_box(edge, Vector3(14.4, 0.48, 0), Vector3(3.2, 0.96, 0.34), tone, true)
		else:
			_box(edge, Vector3(0, 0.48, 0), Vector3(32, 0.96, 0.34), tone, true)
		if level > 0:
			_box(edge, Vector3(0, -0.23, 0), Vector3(32.3, 0.52, 0.48), INK)


func _markings(deck: Transform3D, level: int) -> void:
	var white := g.material(Color("fff1c5"))
	for i in range(-2, 3):
		detail.box(Vector3(5.5, 0.022, 0.11), deck.translated_local(Vector3(0, 0.021, i * 3.1)), white)
	for s: float in [-1, 1]:
		var plate := deck.translated_local(Vector3(s * 15.8, 0.51, 0)).rotated_local(Vector3.UP, -s * PI / 2.0)
		detail.text("NIVEL %d" % (level + 1), 0.65, 0.03, plate, _lit())
