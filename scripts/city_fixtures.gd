extends Node3D

# Los modelos son de Poly Haven y ambientCG (CC0), horneados a mallas ligeras por
# tools/bake_fixtures.gd. Cada modelo se dibuja con un MultiMesh por zona de 2x2 manzanas,
# y lo hecho por código va junto en un GeoBatch por zona, así un tramo de calle lleno de
# cosas cuesta pocas llamadas de dibujo.

const FIX := "res://assets/city/fixtures/%s.res"
const ZONE := 104.0
const NEAR := 55.0
const FAR := 120.0
const SMALL := ["caja", "bolsa", "banco", "reja2", "llanta", "gas", "gas_chico", "diablito", "barril",
	"camara", "generador", "registro", "fruta_apple", "fruta_avocado", "fruta_lemon", "fruta_mango", "fruta_melon"]
# Inicio del jugador y subfusil de arranque (como en street_props.gd)
const KEEP_CLEAR: Array[Vector3] = [Vector3(8.7, 0.0, 18.9), Vector3(10.6, 0.0, 14.3)]
const STREETS := ["AV. DEL PUERTO", "CALLE HIDALGO", "CALLE MORELOS", "AV. JUÁREZ", "CALLE ALLENDE",
	"CALLE ZARAGOZA", "CALLE MATAMOROS", "CALLE GUERRERO", "CALLE ALDAMA", "CALLE ABASOLO", "CALLE MINA",
	"CALLE 5 DE MAYO", "CALLE REFORMA", "CALLE GALEANA", "CALLE OCAMPO", "CALLE MADERO", "CALLE VICTORIA",
	"CALLE COLÓN", "CALLE BRAVO", "CALLE INDEPENDENCIA", "CALLE NIÑOS HÉROES", "CALLE CARRANZA", "CALLE PINO SUÁREZ",
	"CALLE CUAUHTÉMOC", "CALLE LERDO", "CALLE ITURBIDE", "CALLE OBREGÓN"]

var frame := Transform3D.IDENTITY
const BUILD_BUDGET_US := 3500
var _meshes := {}
var _instances := {}  # [zona, nombre] -> Array[Transform3D]
var _batches := {}  # zona -> GeoBatch
var _zone := Vector2i.ZERO
var _rng := RandomNumberGenerator.new()
var _space: PhysicsDirectSpaceState3D
var _probe := PhysicsShapeQueryParameters3D.new()
var _poles := {}  # línea -> Array de [coordenada a lo largo, punto de arriba, zona]
var _counts := {}
# El ejemplo de cada cosa más cercano al centro, para las capturas del bot
var showcase := {}


func build(centers: Array[Vector2], blocks: Array[Vector2], border: float) -> void:
	if not Ajustes.valor("mapa", "mobiliario_calles"):
		return
	# Las fachadas y lo que ya está en la banqueta se leen con rayos, así que hay que esperar
	# a que la física tenga los cuerpos
	await get_tree().physics_frame
	await get_tree().physics_frame
	_space = get_world_3d().direct_space_state
	var sphere := SphereShape3D.new()
	sphere.radius = 0.6
	_probe.shape = sphere
	_probe.collision_mask = 0xFFFFFFFF
	_rng.seed = Ajustes.entero("mapa", "semilla") + 727
	# Construir y publicar primero las cuadras del inicio. Las líneas entre zonas
	# se conectan después, cuando ya se conoce la posición de todos los postes.
	var zones := {}
	for center in centers:
		var key := Vector2i((center / ZONE).floor())
		if not zones.has(key):
			zones[key] = []
		zones[key].append(center)
	var order := zones.keys()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return (Vector2(a) + Vector2.ONE * 0.5).length_squared() < (Vector2(b) + Vector2.ONE * 0.5).length_squared())
	for zone: Vector2i in order:
		_zone = zone
		var deadline := Time.get_ticks_usec() + BUILD_BUDGET_US
		for center: Vector2 in zones[zone]:
			var kind := CityGrid.special_kind(center)
			var built := blocks.has(center)
			for outward: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
				_set_frame(center, outward)
				if outward.x > 0.0 or outward.y > 0.0:
					_poles_side(center, outward, built)
				if kind == "":
					_street_side(center, outward, built)
			if Time.get_ticks_usec() >= deadline:
				await get_tree().process_frame
				deadline = Time.get_ticks_usec() + BUILD_BUDGET_US
		await _commit()
		await get_tree().process_frame
	await _wires()
	_beach(border)
	await _commit()
	_poles.clear()
	_meshes.clear()
	print("Mobiliario: ", _counts)


func _set_frame(center: Vector2, outward: Vector2) -> void:
	var normal := Vector3(outward.x, 0.0, outward.y)
	var tangent := Vector3.UP.cross(normal)
	frame = Transform3D(Basis(tangent, Vector3.UP, normal), Vector3(center.x, CityGrid.SIDEWALK_Y, center.y) + normal * 17.6)


func _at(local: Vector3, angle: float = 0.0, size: float = 1.0, tilt: Basis = Basis.IDENTITY) -> Transform3D:
	var placement := frame * Transform3D(Basis(Vector3.UP, angle) * tilt * Basis.from_scale(Vector3.ONE * size), local)
	placement.origin = CityGrid.lift(placement.origin)
	return placement


func _fixture(name: String, local: Vector3, angle: float, scale: Vector3, tilt: Basis) -> void:
	var placement := _at(local, angle, 1.0, tilt)
	if name == "registro" or name == "coche_lona":
		var normal := CityTerrain.normal_at(placement.origin.x, placement.origin.z)
		placement.basis = Basis(Quaternion(Vector3.UP, normal)) * placement.basis
	placement.basis = placement.basis * Basis.from_scale(scale)
	_put(name, placement)


func _put(name: String, xform: Transform3D) -> void:
	# Lo chico se agrupa por manzana y se deja de dibujar antes; lo grande por zona de 2x2
	var cell := 52.0 if name in SMALL else ZONE
	var key := [Vector2i(floori(xform.origin.x / cell), floori(xform.origin.z / cell)), name]
	if not _instances.has(key):
		_instances[key] = []
	(_instances[key] as Array).append(xform)
	_counts[name] = int(_counts.get(name, 0)) + 1


func _add(name: String, local: Vector3, angle: float = 0.0, size: float = 1.0, tilt: Basis = Basis.IDENTITY) -> void:
	_fixture(name, local, angle, Vector3.ONE * size, tilt)


func _show(kind: String, x: float) -> void:
	var at := _at(Vector3(x, 0.0, 0.0))
	if not showcase.has(kind) or at.origin.length() < (showcase[kind] as Transform3D).origin.length():
		showcase[kind] = at


func _geo() -> GeoBatch:
	if not _batches.has(_zone):
		_batches[_zone] = GeoBatch.new()
	return _batches[_zone]


# Distancia de la fila de faroles a la pared del edificio, -1 si no hay edificio enfrente
func _wall(x: float) -> float:
	var from := CityGrid.lift(frame * Vector3(x, 1.6, 1.0))
	var to := CityGrid.lift(frame * Vector3(x, 1.6, -9.0))
	var hit := _space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
	if hit.is_empty():
		return -1.0
	return -(frame.affine_inverse() * hit.position).z - 0.03


# Hay lugar en la banqueta o el carril: nada con colisión cerca y lejos del inicio del jugador
func _free(local: Vector3, radius: float = 0.6) -> bool:
	var world := CityGrid.lift(frame * local)
	for spot in KEEP_CLEAR:
		if Vector2(world.x - spot.x, world.z - spot.z).length() < 2.6:
			return false
	(_probe.shape as SphereShape3D).radius = radius
	_probe.transform = Transform3D(Basis.IDENTITY, world + Vector3.UP * (radius + 0.25))
	return _space.intersect_shape(_probe, 1).is_empty()


# --- Calle ---------------------------------------------------------------------------------

func _street_side(center: Vector2, outward: Vector2, built: bool) -> void:
	var g := _geo()
	var area := CityGrid.district(Vector3(center.x, 0.0, center.y))
	if built and _rng.randf() < 0.42:
		var point := Vector3(_rng.randf_range(-11.0, 11.0), 0, -1.4)
		if _free(point, 0.85):
			match area:
				"LA ADUANA":
					_add("barril", point)
					_add("diablito", point + Vector3(0.65, 0, 0), 0.35)
				"EL MALECÓN", "LA LOMA":
					_add("banca_madera", point)
				"BARRIO COBRE":
					_add("reja2", point)
					_add("caja", point + Vector3(0.62, 0, 0))
	# Registro de agua en la banqueta
	if _rng.randf() < 0.5:
		var rx := _rng.randf_range(-12.0, 12.0)
		_add("registro", Vector3(rx, 0.004, -0.55), _rng.randf() * TAU)
	# Bolsas de basura amontonadas junto a la esquina
	if built and _rng.randf() < 0.4:
		var bx := 16.6 if _rng.randf() < 0.5 else -16.8
		if _free(Vector3(bx, 0, 0.35), 0.8):
			for i in 2 + _rng.randi() % 3:
				_add("bolsa", Vector3(bx + _rng.randf_range(-0.6, 0.6), 0.0, 0.35 + _rng.randf_range(-0.35, 0.35)), _rng.randf() * TAU, _rng.randf_range(0.85, 1.1))
			if _rng.randf() < 0.5:
				_add("caja", Vector3(bx + 0.8, 0.0, 0.2), _rng.randf())
	# ALTO en una esquina de cada cuadra
	if outward.x < 0.0 or outward.y < 0.0:
		var sx := -17.6
		if _free(Vector3(sx, 0, 0.7), 0.5):
			_sign_post(g, Vector3(sx, 0.0, 0.7), "ALTO", "octagon")
	# Puesto de fruta con lona rosa
	if built and area in ["CENTRO", "BARRIO COBRE"] and _rng.randf() < 0.22:
		var px := _rng.randf_range(-9.0, 9.0)
		if _free(Vector3(px, 0, 0.3), 1.7):
			_puesto(g, Vector3(px, 0.0, 0.2))
			_show("puesto", px)
	# Teléfono público
	if _rng.randf() < 0.12:
		var tx := 15.2 if _rng.randf() < 0.5 else -14.8
		if _free(Vector3(tx, 0, 0.55), 0.5):
			_telefono(g, Vector3(tx, 0.0, 0.55))
			_show("telefono", tx)
	# Contenedor de escombro en el carril de estacionamiento
	if built and area == "LA ADUANA" and _rng.randf() < 0.22:
		var cx := _rng.randf_range(-10.0, 10.0)
		var spot := Vector3(cx, -CityGrid.SIDEWALK_Y, 2.1)
		if _free(spot, 1.3):
			_contenedor(g, spot)
			_show("contenedor", cx)
	# Obra: barreras de concreto en la esquina
	elif _rng.randf() < 0.07:
		var ox := 8.5 if _rng.randf() < 0.5 else -10.0
		var spot := Vector3(ox, -CityGrid.SIDEWALK_Y, 1.9)
		if _free(spot, 1.2) and _free(spot + Vector3(1.6, 0, 0), 0.9):
			_add("barrera", spot, 0.0)
			_show("obra", ox)
			_add("barrera2", spot + Vector3(1.6, 0, 0.05), 0.04)
			g.collider_box(Vector3(3.2, 0.9, 0.6), _at(spot + Vector3(0.8, 0.45, 0)))
	# Tope a media cuadra con su señal
	if (outward.x > 0.0 or outward.y > 0.0) and _rng.randf() < 0.1:
		var tz := _rng.randf_range(-6.0, 6.0)
		_tope(g, Vector3(tz, -CityGrid.SIDEWALK_Y, 8.4))
		_show("tope", tz)
		if _free(Vector3(tz - 7.0, 0, 0.7), 0.4):
			_sign_post(g, Vector3(tz - 7.0, 0.0, 0.7), "TOPE", "diamond")


func _street_name(center: Vector2, outward: Vector2) -> String:
	# La calle de enfrente: corre a lo largo de x si la cara mira a z, y al revés
	var line := center.y + outward.y * 26.0 if outward.x == 0.0 else center.x + outward.x * 26.0
	var index := roundi(line / 52.0 + 0.5) + (100 if outward.x == 0.0 else 0)
	if absf(line) < 1.0:
		return STREETS[0]
	return STREETS[posmod(index * 7 + 3, STREETS.size())]


# --- Postes de concreto ------------------------------------------------------------------

func _poles_side(center: Vector2, outward: Vector2, built: bool) -> void:
	# El puente de Galerías pasa a la altura de los cables de este costado.
	if center == StreetLayouts.MALL and outward.x > 0.0 and CityGrid.half_extent() > StreetLayouts.GARAGE.x:
		return
	var line_key := "x%d" % roundi(center.x) if outward.x > 0.0 else "z%d" % roundi(center.y)
	for along: float in [-16.8, 3.0]:
		var spot := Vector3(along, 0.0, 0.75)
		if not _free(spot, 0.4):
			spot.x += 1.6
			if not _free(spot, 0.4):
				continue
		var g := _geo()
		# En la ciudad colonial los postes son de madera
		var key := g.material(Color("5d4f41") if ColonialMundo.actual != null else Color("9c9a92"), 0.9)
		var base := _at(spot)
		g.cyl(0.1, 0.17, 10.6, base.translated_local(Vector3(0, 5.3, 0)), key, 8)
		g.collider_box(Vector3(0.34, 2.4, 0.34), base.translated_local(Vector3(0, 1.2, 0)))
		if along < 0.0:
			_street_plate(_street_name(center, outward), spot + Vector3(0, 3.1, 0.19))
		# Cruceta con tres aisladores, perpendicular a la calle
		var steel := g.material(Color("5b5f62"), 0.5, 0.6)
		g.box(Vector3(0.1, 0.1, 2.0), base.translated_local(Vector3(0, 9.6, 0.0)), steel)
		g.box(Vector3(0.05, 0.05, 1.2), base.translated_local(Vector3(0, 9.25, 0.35)) * Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3.ZERO), steel)
		var porcelain := g.material(Color("d9dcd8"), 0.4)
		for dz: float in [-0.85, 0.0, 0.85]:
			g.cyl(0.05, 0.07, 0.22, base.translated_local(Vector3(0, 9.76, dz)), porcelain, 6)
		# Abrazadera del cable de teléfono
		g.box(Vector3(0.12, 0.08, 0.3), base.translated_local(Vector3(0, 7.0, 0.1)), steel)
		# Transformador en uno de cada cuatro
		if _rng.randf() < 0.25:
			var gray := g.material(Color("7e8487"), 0.55, 0.3)
			g.cyl(0.32, 0.32, 1.1, base.translated_local(Vector3(0, 8.3, -0.42)), gray, 10)
			g.cyl(0.34, 0.34, 0.06, base.translated_local(Vector3(0, 8.88, -0.42)), gray, 10)
		var world_top := base.origin
		var along_world := world_top.z if outward.x > 0.0 else world_top.x
		if not _poles.has(line_key):
			_poles[line_key] = []
		(_poles[line_key] as Array).append([along_world, base, _zone])
		# Acometida a la casa de enfrente
		var w := _wall(spot.x) if built else -1.0
		if w > 0.6 and _rng.randf() < 0.7:
			_wire(g, base * Vector3(0, 7.0, 0.1), _at(Vector3(spot.x + 0.8, 4.3, -w + 0.05)).origin, 0.35)
		_counts["poste"] = int(_counts.get("poste", 0)) + 1


func _wires() -> void:
	var deadline := Time.get_ticks_usec() + BUILD_BUDGET_US
	for line_key: String in _poles:
		var list: Array = _poles[line_key]
		list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for i in range(1, list.size()):
			var a: Array = list[i - 1]
			var b: Array = list[i]
			var gap: float = b[0] - a[0]
			if gap > 42.0 or gap < 3.0:
				continue
			_zone = a[2]
			var g := _geo()
			var ta: Transform3D = a[1]
			var tb: Transform3D = b[1]
			var sag := 0.35 + gap * 0.022
			for dz: float in [-0.85, 0.0, 0.85]:
				_wire(g, ta * Vector3(0, 9.88, dz), tb * Vector3(0, 9.88, dz), sag)
			_wire(g, ta * Vector3(0, 7.0, 0.22), tb * Vector3(0, 7.0, 0.22), sag * 1.4)
			_wire(g, ta * Vector3(0, 6.5, 0.22), tb * Vector3(0, 6.5, 0.22), sag * 1.6)
			if Time.get_ticks_usec() >= deadline:
				await get_tree().process_frame
				deadline = Time.get_ticks_usec() + BUILD_BUDGET_US


func _wire(g: GeoBatch, a: Vector3, b: Vector3, sag: float) -> void:
	var key := g.material(Color("1b1b1b"), 0.7)
	var steps := clampi(ceili(a.distance_to(b) / 5.0), 3, 8)
	g.cable(a, b, sag, steps, key)


# --- Piezas hechas por código ------------------------------------------------------------

func _street_plate(text: String, local: Vector3) -> void:
	var g := _geo()
	var width := maxf(1.2, text.length() * 0.095 + 0.25)
	g.box(Vector3(width, 0.36, 0.03), _at(local), g.material(Color("f4f4f0"), 0.6))
	g.box(Vector3(width - 0.08, 0.28, 0.035), _at(local + Vector3(0, 0, 0.005)), g.material(Color("1f4f9c"), 0.6))
	g.text(text, 0.15, 0.0, _at(local + Vector3(0, -0.01, 0.028)), g.material(Color.WHITE, 0.6))


func _puesto(g: GeoBatch, local: Vector3) -> void:
	var w := 2.6
	var d := 1.5
	var h := 2.15
	var steel := g.material(Color("9aa1a6"), 0.4, 0.8)
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			g.box(Vector3(0.04, h, 0.04), _at(local + Vector3(cx * w * 0.5, h * 0.5, cz * d * 0.5)), steel)
	var colonial := ColonialMundo.actual != null
	var pink := g.material(Color("c9bb9d") if colonial else Color("e0447e"), 0.95)
	g.box(Vector3(w + 0.5, 0.03, d + 0.5), _at(local + Vector3(0, h + 0.05, 0), 0.0, 1.0, Basis(Vector3.RIGHT, deg_to_rad(6.0))), pink)
	g.box(Vector3(w + 0.5, 0.25, 0.02), _at(local + Vector3(0, h - 0.1, d * 0.5 + 0.27)), pink)
	g.box(Vector3(w - 0.1, 0.05, d - 0.3), _at(local + Vector3(0, 0.82, 0.05)), g.material(Color("8a6a46")))
	g.box(Vector3(w - 0.2, 0.8, 0.03), _at(local + Vector3(0, 0.4, d * 0.5 - 0.08)), g.material(Color("6b5a45") if colonial else Color("2f6aa8")))
	g.collider_box(Vector3(w, 1.0, d), _at(local + Vector3(0, 0.5, 0)))
	var fruits := ["fruta_mango", "fruta_avocado", "fruta_lemon", "fruta_apple"]
	var sizes := {"fruta_mango": 0.13, "fruta_avocado": 0.1, "fruta_lemon": 0.08, "fruta_apple": 0.1}
	for i in 4:
		var at := local + Vector3(-0.95 + 0.63 * i, 0.845, 0.2)
		_add("reja2", at, PI * 0.5)
		var fruit: String = fruits[(i + _rng.randi()) % 4]
		var step: float = sizes[fruit]
		for ix in int(0.36 / step):
			for iz in int(0.42 / step):
				_add(fruit, at + Vector3(-0.18 + step * (ix + 0.5), 0.2 + _rng.randf_range(0.0, 0.03), -0.21 + step * (iz + 0.5)), _rng.randf() * TAU)
	for i in 3:
		_add("fruta_melon", local + Vector3(-1.5 + 0.27 * i, 0.0, 0.75 + 0.05 * i), 0.4 * i)
	_add("generador", local + Vector3(1.55, 0.0, -0.45), 1.2)
	_add("banco", local + Vector3(0.6, 0.0, -0.55), 0.3)


func _tope(g: GeoBatch, local: Vector3) -> void:
	# Cruza la calle de banqueta a banqueta, con franjas amarillas y negras
	var width := 15.0
	var stripes := 10
	for i in stripes:
		var z := 0.9 + width * (i + 0.5) / stripes - 7.5 - 0.9
		var color := Color("f2c230") if i % 2 == 0 else Color("1d1d1d")
		g.cyl(0.42, 0.42, width / stripes, _at(local + Vector3(0, 0, z), 0.0, 1.0, Basis(Vector3.RIGHT, PI * 0.5)) * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.24)), Vector3.ZERO), g.material(color, 0.85), 12)


func _sign_post(g: GeoBatch, local: Vector3, text: String, shape: String) -> void:
	g.cyl(0.04, 0.04, 2.6, _at(local + Vector3(0, 1.3, 0)), g.material(Color("8f969b"), 0.4, 0.8), 6)
	var top := local + Vector3(0, 2.35, 0.05)
	if shape == "octagon":
		g.cyl(0.38, 0.38, 0.02, _at(top, 0.0, 1.0, Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, PI / 8.0)), g.material(Color("c8102e"), 0.6), 8)
		g.text(text, 0.26, 0.0, _at(top + Vector3(0, -0.02, 0.013)), g.material(Color.WHITE, 0.6))
	else:
		g.box(Vector3(0.55, 0.55, 0.02), _at(top, 0.0, 1.0, Basis(Vector3.BACK, PI * 0.25)), g.material(Color("f2c230"), 0.6))
		g.text(text, 0.17, 0.0, _at(top + Vector3(0, -0.01, 0.013)), g.material(Color("111111"), 0.6))


func _telefono(g: GeoBatch, local: Vector3) -> void:
	g.box(Vector3(0.12, 1.3, 0.12), _at(local + Vector3(0, 0.65, 0)), g.material(Color("6d7378"), 0.5, 0.6))
	g.box(Vector3(0.48, 0.62, 0.28), _at(local + Vector3(0, 1.55, 0.06)), g.material(Color("b9bdbf"), 0.5, 0.5))
	g.box(Vector3(0.62, 0.18, 0.4), _at(local + Vector3(0, 1.95, 0.08)), g.material(Color("1f5aa6"), 0.6))
	g.text("TELÉFONO", 0.1, 0.003, _at(local + Vector3(0, 1.94, 0.282)), g.material(Color.WHITE, 0.6))
	g.box(Vector3(0.09, 0.26, 0.07), _at(local + Vector3(-0.16, 1.55, 0.23)), g.material(Color("202020"), 0.5))
	g.box(Vector3(0.18, 0.22, 0.02), _at(local + Vector3(0.07, 1.55, 0.2)), g.material(Color("303436"), 0.4))
	g.collider_box(Vector3(0.3, 2.0, 0.3), _at(local + Vector3(0, 1.0, 0)))


func _contenedor(g: GeoBatch, local: Vector3) -> void:
	g.box(Vector3(1.9, 1.15, 1.05), _at(local + Vector3(0, 0.75, 0)), g.material(Color("2f6b3a"), 0.6, 0.5), false)
	g.box(Vector3(1.95, 0.06, 1.1), _at(local + Vector3(0, 1.36, 0.02), 0.0, 1.0, Basis(Vector3.RIGHT, deg_to_rad(-5.0))), g.material(Color("244f2c"), 0.6, 0.5))
	for x: float in [-0.75, 0.75]:
		for z: float in [-0.4, 0.4]:
			g.cyl(0.08, 0.08, 0.17, _at(local + Vector3(x, 0.085, z), 0.0, 1.0, Basis(Vector3.BACK, PI * 0.5)), g.material(Color("1a1a1a")), 8)
	g.text("NO TIRAR ESCOMBRO", 0.11, 0.003, _at(local + Vector3(0, 0.85, 0.528)), g.material(Color("f0f0f0")))
	g.collider_box(Vector3(1.9, 1.3, 1.05), _at(local + Vector3(0, 0.75, 0)))


# --- Malecón ------------------------------------------------------------------------------

func _beach(border: float) -> void:
	# Con la costa nueva el malecón lo amuebla borde_mundo.gd
	if Costa.activa():
		return
	# Mesas de picnic y bancas de madera entre las palmeras del malecón
	var z := -border + 22.0
	var i := 0
	while z < border - 20.0:
		if absf(z) > 14.0 and i % 2 == 0 and (not Isla.enabled or Isla.bridge_clearance(z) > 4.0):
			_zone = Vector2i(floori((border - 4.4) / ZONE), floori(z / ZONE))
			frame = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(border - 4.4, 0.0, z))
			if i % 4 == 0:
				_add("picnic", Vector3.ZERO, PI * 0.5 + _rng.randf_range(-0.1, 0.1))
				_show("picnic", 0.0)
				_geo().collider_box(Vector3(2.2, 0.75, 3.0), _at(Vector3(0, 0.37, 0), PI * 0.5))
				if _rng.randf() < 0.5:
					_add("bolsa", Vector3(-2.2, 0.0, 1.0), _rng.randf() * TAU)
			else:
				_add("banca_madera", Vector3(0.0, 0.0, 0.6), PI, 1.1)
		z += 20.0
		i += 1


# --- Dibujo --------------------------------------------------------------------------------

func _mesh(name: String) -> Mesh:
	if not _meshes.has(name):
		_meshes[name] = load(FIX % name)
	return _meshes[name]


func _commit() -> void:
	var deadline := Time.get_ticks_usec() + BUILD_BUDGET_US
	for key: Array in _instances:
		var name: String = key[1]
		var list: Array = _instances[key]
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = _mesh(name)
		multimesh.instance_count = list.size()
		for i in list.size():
			multimesh.set_instance_transform(i, list[i])
		var node := MultiMeshInstance3D.new()
		node.name = "%s_%d_%d" % [name, key[0].x, key[0].y]
		node.multimesh = multimesh
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_end = NEAR if name in SMALL else FAR
		node.visibility_range_end_margin = 8.0
		add_child(node)
		if Time.get_ticks_usec() >= deadline:
			await get_tree().process_frame
			deadline = Time.get_ticks_usec() + BUILD_BUDGET_US
	for zone: Vector2i in _batches:
		var batch: GeoBatch = _batches[zone]
		batch.commit(self, FAR, false)
		if Time.get_ticks_usec() >= deadline:
			await get_tree().process_frame
			deadline = Time.get_ticks_usec() + BUILD_BUDGET_US
	_instances.clear()
	_batches.clear()
