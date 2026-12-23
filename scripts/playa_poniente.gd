extends RefCounted

## Playa Poniente: hotel de tres pisos con alberca, club de playa, mariscos, palapas, muelle con lanchas y
## el rincón de los pescadores. La Costera se traza en scripts/ensanche.gd; los edificios salen de
## tools/build_playa.py.

const LANCHAS := ["barco_008", "barco_010", "barco_015", "barco_018", "barco_022", "barco_028", "barco_012", "barco_020"]
const MUELLE_X := -622.0

var m: ColonialMundo
var b: Node3D  # barrios_nuevos.gd
var planner: LotPlanner


func _init(world: ColonialMundo, barrios: Node3D) -> void:
	m = world
	b = barrios
	planner = LotPlanner.new(Rect2(-812, 316, 352, 150), 704)


## Punto de la playa a `s` metros del agua
static func orilla(x: float, s: float) -> Vector2:
	var z := 470.0
	while z > 330.0 and Ensanche.shore(Vector2(x, z)) < s:
		z -= 0.5
	return Vector2(x, z)


func _pone(id: String, at: Vector2, yaw: float, nivel := NAN) -> void:
	m.edificio(id, at, yaw, "malecon", 0.0, false, nivel)
	planner.claim(LotPlanner.rect_polygon(at, Colonial.planta(id), yaw))


## Letras en la banda de un edificio, en su propio frente
func _letras(at: Vector2, yaw: float, local: Vector3, texto: String, size: float, color := "f6f0e2") -> void:
	var base := Transform3D(Basis(Vector3.UP, yaw), CityGrid.lift(Vector3(at.x, 0.0, at.y)))
	b._g.text(texto, size, 0.05, base.translated_local(local), b._g.material(Color(color)))


func build() -> void:
	var hotel := Vector2(-668, 365)
	_pone("hotel_playa", hotel, 0.0)
	var atras := Transform3D(Basis(Vector3.UP, PI), CityGrid.lift(Vector3(hotel.x, 0.0, hotel.y)))
	b._g.text("HOTEL PONIENTE", 1.3, 0.08, atras.translated_local(Vector3(0, 11.7, 15.3)), b._g.material(Color("f6f0e2")))
	_estacionamiento(Vector2(-730, 365), 5)
	var club := orilla(-704, 26.0)
	_pone("club_playa", club, 0.0)
	var mariscos := orilla(-655, 22.0)
	_pone("marisqueria", mariscos, 0.0)
	_pone("marisqueria", orilla(-566, 27.0), 0.12)
	for x: float in [-734.0, -606.0, -520.0]:
		_pone("salvavidas", orilla(x, 13.0), 0.0)
	_muelle()
	_palapas()
	_red(orilla(-684, 12.5))
	_red(orilla(-540, 15.0))
	_pescadores()
	# Palmeras en dos hileras flojas y en los jardines del hotel
	for x in range(-790, -470, 9):
		var p := orilla(x + sin(x * 1.7) * 3.0, 31.0 + 5.0 * sin(x * 0.9))
		if _libre(p, 1.6):
			b._palm(p)
			planner.claim(LotPlanner.rect_polygon(p, Vector2(1.6, 1.6), 0.0))
	for k in 9:
		for z: float in [346.0, 383.0]:
			var p := Vector2(-694.0 + k * 6.4, z)
			if _libre(p, 1.0):
				b._palm(p)
				planner.claim(LotPlanner.rect_polygon(p, Vector2(1.4, 1.4), 0.0))
	_faroles()
	b._scatter(planner, Rect2(-800, 326, 330, 90), 90, ["arbusto_grande_flores", "arbusto_flores", "arbusto_grande", "tabachin_3"])
	b._sign(Vector2(-640, 383), PI, "PLAYA PONIENTE", "1f6f78")
	b._sign(Vector2(-778, 370), PI * 0.75, "PLAYA PONIENTE", "1f6f78")


func _libre(p: Vector2, radio: float) -> bool:
	return planner.fits(LotPlanner.rect_polygon(p, Vector2.ONE * radio * 2.0, 0.0), 1.6, 1.0)


## Losa con cajones pintados y coches parados
func _estacionamiento(c: Vector2, coches: int) -> void:
	var half := Vector2(15.5, 9.0)
	if not planner.fits(LotPlanner.rect_polygon(c, half * 2.0, 0.0), 0.4, 1.0):
		half = Vector2(12.0, 7.5)
	planner.claim(LotPlanner.rect_polygon(c, half * 2.0, 0.0))
	m.explanada(c, half, 0.08)
	var n := int(half.x * 2.0 / 2.9)
	for k in n + 1:
		for s: float in [-1.0, 1.0]:
			var p := c + Vector2(-half.x + 0.2 + k * 2.9, s * (half.y - 2.6))
			b._box(Vector3(0.12, 0.03, 4.8), b._at(p, 0.11), "f2efe4")
	for k in coches:
		var spot := c + Vector2(-half.x + 1.65 + 2.9 * ((k * 3) % n), (half.y - 2.6) * (1.0 if k % 2 else -1.0))
		aparca(["blue-sedan-car", "brown-hatchback-car", "compact-cargo-van"][k % 3], spot, 0.0 if k % 2 else PI)


static func aparca(modelo: String, p: Vector2, yaw: float) -> void:
	var car := (load("res://scenes/car.tscn") as PackedScene).instantiate() as DriveableCar
	car.definition = load("res://assets/vehicles/%s.tres" % modelo)
	car.transform = Transform3D(Basis(Vector3.UP, yaw), CityGrid.lift(Vector3(p.x, 0.45, p.y)))
	Ensanche.estacionados.append(car)


## Muelle de madera en T con lanchas amarradas y una palapa en la punta
func _muelle() -> void:
	var desde := orilla(MUELLE_X, 16.0)
	var hasta := orilla(MUELLE_X, 0.0) + Vector2(0, 62.0)
	var y := maxf(Ensanche.SEA_Y + 1.7, CityGrid.ground_y(desde.x, desde.y) + 0.12)
	planner.claim(LotPlanner.rect_polygon((desde + hasta) * 0.5, Vector2(5.0, desde.distance_to(hasta)), 0.0))
	var largo := hasta.y - desde.y
	var tablas := ["8f7350", "9a7d58", "86694a"]
	var n := int(largo / 3.0)
	for k in n:
		b._box(Vector3(3.4, 0.16, 2.94), Transform3D(Basis.IDENTITY, Vector3(MUELLE_X, y, desde.y + (k + 0.5) * largo / n)), tablas[k % 3])
	b._g.collider_box(Vector3(3.4, 0.3, largo), Transform3D(Basis.IDENTITY, Vector3(MUELLE_X, y - 0.07, desde.y + largo * 0.5)))
	b._box(Vector3(22.0, 0.16, 5.0), Transform3D(Basis.IDENTITY, Vector3(MUELLE_X, y, hasta.y + 2.4)), tablas[1])
	b._g.collider_box(Vector3(22.0, 0.3, 5.0), Transform3D(Basis.IDENTITY, Vector3(MUELLE_X, y - 0.07, hasta.y + 2.4)))
	# Rampa corta para subir desde la arena
	b._g.collider_box(Vector3(3.4, 0.2, 2.4), Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(MUELLE_X, y - 0.2, desde.y - 0.9)))
	b._box(Vector3(3.4, 0.14, 2.4), Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(MUELLE_X, y - 0.2, desde.y - 0.9)), tablas[0])
	for k in range(0, n + 1, 2):
		for s: float in [-1.0, 1.0]:
			var z := desde.y + k * largo / n
			b._g.cyl(0.13, 0.15, 5.4, Transform3D(Basis.IDENTITY, Vector3(MUELLE_X + s * 1.62, y - 1.7, z)), b._g.material(Color("5d4a35")), 7)
	for x: float in [-10.6, -5.3, 5.3, 10.6]:
		for z: float in [0.3, 4.6]:
			b._g.cyl(0.13, 0.15, 5.4, Transform3D(Basis.IDENTITY, Vector3(MUELLE_X + x, y - 1.7, hasta.y + z)), b._g.material(Color("5d4a35")), 7)
	# Faroles de barco cada tanto
	for k in range(2, n, 5):
		var z := desde.y + k * largo / n
		b._g.cyl(0.05, 0.05, 2.6, Transform3D(Basis.IDENTITY, Vector3(MUELLE_X + 1.55, y + 1.3, z)), b._g.material(Color("3a3f42")), 6)
		b._g.sphere(0.17, Transform3D(Basis.IDENTITY, Vector3(MUELLE_X + 1.55, y + 2.7, z)), b._g.material(Color("ffe2a8"), 0.5, 0.0, 1.4), 8)
	for k in 6:
		var s := -1.0 if k % 2 else 1.0
		var at := Vector3(MUELLE_X + s * 4.6, Ensanche.SEA_Y - 0.35, desde.y + largo * (0.46 + 0.17 * (k / 2)))
		b._kits.add(LANCHAS[k], Transform3D(Basis(Vector3.UP, PI * (0.0 if k % 3 else 1.0) + 0.06 * k), at))
	for k in 3:
		b._kits.add(LANCHAS[(k + 5) % 8], Transform3D(Basis(Vector3.UP, 1.3 * k), Vector3(MUELLE_X - 60.0 + k * 58.0, Ensanche.SEA_Y - 0.35, hasta.y - 14.0 + 9.0 * k)))


func _palapas() -> void:
	var k := 0
	for x in range(-786, -474, 11):
		k += 1
		for fila in 2:
			var p := orilla(x + fila * 5.0 + sin(x * 0.7) * 1.4, 14.0 + fila * 8.5)
			if (k + fila * 2) % 7 == 0 or not planner.fits(LotPlanner.rect_polygon(p, Vector2(6.4, 6.4), 0.0), 2.0, 1.0):
				continue
			if fila == 1 and k % 3 == 0:
				b._umbrella(p, ["e07b2e", "2f79b8", "d6517f", "3c9a5a"][k % 4])
				planner.claim(LotPlanner.rect_polygon(p, Vector2(4, 4), 0.0))
				continue
			_pone("palapa", p, sin(x * 2.3) * 0.3)


## Red de voleibol
func _red(p: Vector2) -> void:
	if not planner.fits(LotPlanner.rect_polygon(p, Vector2(10, 9), 0.0), 1.5, 1.0):
		p += Vector2(9, 0)
	planner.claim(LotPlanner.rect_polygon(p, Vector2(10, 9), 0.0))
	for s: float in [-1.0, 1.0]:
		b._g.cyl(0.05, 0.05, 2.5, b._at(p + Vector2(0, s * 4.2), 1.25), b._g.material(Color("e8e4d8")), 6, true)
	for k in 4:
		b._box(Vector3(0.02, 0.03, 8.4), b._at(p, 1.55 + 0.28 * k), "f2efe4")
	for k in 15:
		b._box(Vector3(0.02, 0.86, 0.03), b._at(p + Vector2(0, -4.2 + 0.6 * k), 1.97), "f2efe4")


## Lanchas varadas, redes tendidas y una casita de lámina en la punta oriente
func _pescadores() -> void:
	for k in 5:
		var p := orilla(-506.0 + k * 7.5, 9.0 + 2.0 * (k % 2))
		if not planner.fits(LotPlanner.rect_polygon(p, Vector2(3.4, 6.5), 0.0), 1.5, 1.0):
			continue
		planner.claim(LotPlanner.rect_polygon(p, Vector2(3.4, 6.5), 0.0))
		b._prop("lancha_remos" if k % 2 else LANCHAS[k], p, 0.25 * sin(k * 2.0), 1.0, true)
	for k in 2:
		var spot := planner.find_spot(Colonial.planta("g_lamina"), orilla(-500.0 + k * 13.0, 34.0), orilla(-500.0 + k * 13.0, 0.0), 14.0)
		if not spot.is_empty():
			_pone("g_lamina", spot[0], spot[1])
	var tendido := orilla(-488.0, 22.0)
	for k in 4:
		var p := tendido + Vector2(k * 2.6, 0)
		b._g.cyl(0.05, 0.06, 2.0, b._at(p, 1.0), b._g.material(Color("6b5640")), 5)
		if k < 3:
			b._box(Vector3(2.5, 1.1, 0.02), b._at(p + Vector2(1.3, 0), 1.3), "4f7f7a")


## Faroles y bancas del lado de la arena de la Costera
func _faroles() -> void:
	var line: PackedVector2Array = Ensanche.calles["Costera Poniente"]
	for i in range(1, line.size() - 1, 2):
		var along := (line[i + 1] - line[i]).normalized()
		var normal := Vector2(-along.y, along.x)
		if normal.y < 0.0:
			normal = -normal
		var p := line[i] + normal * 6.4
		m.suelto("farola", p, 0.0, 1.0, false, 0.02)
		if i % 4 == 1 and _libre(p + along * 3.0 + normal * 0.9, 0.8):
			m.suelto("banca", p + along * 3.0 + normal * 0.9, atan2(normal.x, normal.y), 1.0, true, 0.02)


static func paseos() -> Array:
	var ruta := PackedVector2Array()
	for x in range(-770, -480, 24):
		ruta.append(orilla(x, 7.5))
	var ida := ruta.duplicate()
	ida.reverse()
	ruta.append_array(ida.slice(1, ida.size() - 1))
	return [[ruta, 12]]
