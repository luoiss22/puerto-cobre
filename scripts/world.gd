extends Node3D

const SURFACE_SHADER: Shader = preload("res://shaders/surface.gdshader")
const CAR_SCENE: PackedScene = preload("res://scenes/car.tscn")
const CIVILIAN_CARS: Array[VehicleDefinition] = [
	preload("res://assets/vehicles/blue-sedan-car.tres"),
	preload("res://assets/vehicles/brown-hatchback-car.tres"),
	preload("res://assets/vehicles/compact-cargo-van.tres"),
	preload("res://assets/vehicles/yellow-taxi-cab.tres"),
]
const ASPHALT := Color("3c494d")
const SIDEWALK := Color("d2bfa1")
## Concreto del muelle de carga
const PATIO := Color("8f8d86")
## Losa del malecón; la de las banquetas pinta de amarillo su borde
const PASEO := Color("cdbf9f")

var _materials: Dictionary = {}
var _instances: Dictionary = {}
var _surfaces: Dictionary = {}
var _solid_boxes: Dictionary[Vector3, BoxShape3D] = {}
var _palm_bases: Array[Vector3] = []
var _rng := RandomNumberGenerator.new()
var _blocks: Array[Vector2] = []
var _parks: Array[Vector2] = []


func _ready() -> void:
	_load_paving_detail(get_tree(), _material(ASPHALT), _material(SIDEWALK))
	_rng.seed = Ajustes.entero("mapa", "semilla")
	var border := CityGrid.border()
	CityGrid.prepare_terrain()
	var edge: Array[Material] = [_material(Color("b6a38a")), _material(Color("6d8a55")), _material(PASEO), _material(PATIO)]
	CityTerrain.build_ground(self, border + 2.0, _material(ASPHALT), _material(Color("b6a38a")), edge)
	var centers := CityGrid.block_centers()
	_build_sidewalks(centers)
	var tower_block := MegaTower.block()
	ColonialMundo.actual = null
	Moderna.limpiar()
	if Ajustes.valor("mapa", "colonial"):
		add_child(ColonialMundo.new())
		ColonialMundo.actual.usar_suelo(_material(SIDEWALK))
	GeoBatch.sobrio = ColonialMundo.actual != null
	var specials: Array[Vector2] = []
	var neighborhoods := preload("res://scripts/neighborhoods.gd").new()
	add_child(neighborhoods)
	neighborhoods.load_catalog(centers, tower_block)
	for center in centers:
		if center.is_equal_approx(tower_block):
			var tower := MegaTower.new()
			add_child(tower)
			tower.build(center)
		elif CityGrid.special_kind(center) != "":
			specials.append(center)
		elif CityGrid.is_park(center):
			_parks.append(center)
			_park(center)
		else:
			_blocks.append(center)
			neighborhoods.build_block(center)
	CityGrid.register_ground(_parks)
	# Dejar libres las entradas de vehículos y los dos túneles.
	var street_lots := centers.duplicate()
	for site: Vector2 in StreetLayouts.DRIVEWAYS:
		street_lots.erase(site)
	var palms := preload("res://scripts/coastal_palms.gd").new()
	add_child(palms)
	var furniture := preload("res://scripts/street_furniture.gd").new()
	add_child(furniture)
	furniture.build(street_lots)
	var props := preload("res://scripts/street_props.gd").new()
	add_child(props)
	props.build(street_lots)
	var fixtures := preload("res://scripts/city_fixtures.gd").new()
	fixtures.name = "CityFixtures"
	add_child(fixtures)
	fixtures.build(street_lots, _blocks, border)
	var ramps := preload("res://scripts/stunt_ramps.gd").new()
	add_child(ramps)
	ramps.build()
	_border_wall(border)
	var palm_z := -border + 12.0
	while palm_z < border - 10.0 and not Costa.activa():
		if not Isla.enabled or Isla.bridge_clearance(palm_z) > 6.0:
			_palm_bases.append(Vector3(border - 8.0, 0.0, palm_z))
		if absf(palm_z) > 10.0:
			_palm_bases.append(Vector3(-border + 14.0, 0.0, palm_z))
		palm_z += 20.0
	var districts := preload("res://scripts/district_scene.gd").new()
	add_child(districts)
	districts.build(_palm_bases, neighborhoods)
	var barrios := preload("res://scripts/barrios_nuevos.gd").new()
	barrios.name = "BarriosNuevos"
	add_child(barrios)
	barrios.build(_palm_bases, neighborhoods)
	neighborhoods.finish()
	neighborhoods.refresh_draw_distance()
	if Costa.activa():
		# Antes que las palmeras: agrega las del malecón y las puntas
		var orilla := preload("res://scripts/borde_mundo.gd").new()
		orilla.name = "Borde"
		add_child(orilla)
		orilla.build(_palm_bases)
	palms.build(street_lots, _palm_bases)
	var landmarks := CityLandmarks.new()
	add_child(landmarks)
	landmarks.build(_parks)
	var iconic := preload("res://scripts/iconic_places.gd").new()
	add_child(iconic)
	iconic.build(specials, border)
	if ColonialMundo.actual != null:
		ColonialMundo.actual.cerrar()
		RelieveOclusor.poner(self)
	GeoBatch.sobrio = false
	if Ensanche.enabled:
		var ensanche := preload("res://scripts/ensanche_mundo.gd").new()
		ensanche.name = "Ensanche"
		add_child(ensanche)
		ensanche.build()
	if Isla.enabled:
		var isla := preload("res://scripts/isla_mundo.gd").new()
		isla.name = "Isla"
		add_child(isla)
		isla.build()
	if GranPlata.enabled:
		var grande := preload("res://scripts/gran_plata_mundo.gd").new()
		grande.name = "GranPlata"
		add_child(grande)
		grande.build()
		if Muralla.activa():
			var muralla := preload("res://scripts/muralla_mundo.gd").new()
			muralla.name = "Muralla"
			add_child(muralla)
			muralla.build()
		if Ciudad.activa():
			var ciudad := preload("res://scripts/ciudad_mundo.gd").new()
			ciudad.name = "Ciudad"
			add_child(ciudad)
			ciudad.build()
			ciudad.poblar(self)
	if Volcan.enabled:
		var volcan := preload("res://scripts/volcan_mundo.gd").new()
		volcan.name = "Volcan"
		add_child(volcan)
		volcan.build()
	if Cardenillo.enabled:
		var cardenillo := preload("res://scripts/cardenillo_mundo.gd").new()
		cardenillo.name = "Cardenillo"
		add_child(cardenillo)
		cardenillo.build()
	var welcome := Label3D.new()
	welcome.text = "PUERTO COBRE\nEL MALECÓN"
	welcome.font_size = 64
	welcome.pixel_size = 0.018
	welcome.modulate = Color("fff0d4")
	welcome.outline_modulate = Color("203e49")
	welcome.outline_size = 12
	var sign_ground := CityGrid.ground_y(0.0, -border + 5.8)
	welcome.position = Vector3(0.0, sign_ground + 5.5, -border + 5.95)
	add_child(welcome)
	# El letrero va pintado en un tablero sobre dos postes, no flotando en el aire
	_box(Vector3(10.4, 3.0, 0.25), Vector3(0.0, sign_ground + 5.5, -border + 5.8), Color("2f5d68"))
	for side in [-1.0, 1.0]:
		_solid_box(Vector3(0.35, 7.6, 0.35), Vector3(side * 5.4, CityGrid.ground_y(side * 5.4, -border + 5.8) + 3.5, -border + 5.8), Color("8d8676"))
	_flush_surfaces()
	_flush_geometry()
	_solid_boxes.clear()
	_populate_sidewalks()
	_spawn_traffic()
	_spawn_parked()
	_spawn_parked_in_districts()
	_spawn_pickups()
	add_child(CityNavigation.new())
	call_deferred("_mark_parking")
	var far_view := Maqueta.new()
	far_view.name = "Maqueta"
	add_child(far_view)


## Superficie que sigue el terreno, una por color, que _flush_surfaces convierte en malla
func _surface(color: Color) -> SurfaceTool:
	if not _surfaces.has(color):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_surfaces[color] = st
	return _surfaces[color]


func _flush_surfaces() -> void:
	for color: Color in _surfaces:
		var instance := MeshInstance3D.new()
		instance.mesh = (_surfaces[color] as SurfaceTool).commit()
		instance.material_override = _material(color)
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(instance)
	_surfaces.clear()


## Muro bajo del borde de la ciudad, que sube y baja con el terreno
func _border_wall(border: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners: Array[Vector2] = [Vector2(-border, -border), Vector2(border, -border), Vector2(border, border), Vector2(-border, border)]
	for side in 4:
		var from := corners[side]
		var to := corners[(side + 1) % 4]
		if Costa.activa():
			# Al oriente hay barandal con pasos a la playa y al norte el muelle; se sale a las puntas por aberturas
			if side == 1:
				continue
			if side == 0 and Ensanche.enabled:
				# La ciudad sigue hacia el norte: el muro solo queda junto al muelle
				CityTerrain.wall(st, Vector2(128.0, -border), Vector2(Costa.MUELLE.x, -border), 1.0, 1.5, 4.0)
				CityTerrain.wall(st, Vector2(Costa.MUELLE.y, -border), to, 1.0, 1.5, 4.0)
				continue
			if side == 3 and Ensanche.enabled:
				continue
			if side == 0:
				CityTerrain.wall(st, from, Vector2(-304.0, -border), 1.0, 1.5, 4.0)
				CityTerrain.wall(st, Vector2(-296.0, -border), Vector2(58.0, -border), 1.0, 1.5, 4.0)
				CityTerrain.wall(st, Vector2(66.0, -border), Vector2(Costa.MUELLE.x, -border), 1.0, 1.5, 4.0)
				CityTerrain.wall(st, Vector2(Costa.MUELLE.y, -border), to, 1.0, 1.5, 4.0)
				continue
			if side == 3:
				for paso: Array in Costa.PASOS:
					CityTerrain.wall(st, from, Vector2(-border, float(paso[0]) + float(paso[1])), 1.0, 1.5, 4.0)
					from = Vector2(-border, float(paso[0]) - float(paso[1]))
		# La misma abertura en la malla y la colisión del muro.
		if Isla.enabled and side == 1:
			var gap := Isla.BRIDGE_HALF + 0.8
			for z: float in Isla.BRIDGE_ROWS:
				CityTerrain.wall(st, from, Vector2(border, z - gap), 1.0, 1.5, 4.0)
				from = Vector2(border, z + gap)
		# Abertura del muro sur para la Puente del Tizón
		if Volcan.enabled and side == 2:
			var opening := Volcan.CAUSE_HALF + 0.8
			CityTerrain.wall(st, from, Vector2(Volcan.CAUSE_X + opening, border), 1.0, 1.5, 4.0)
			from = Vector2(Volcan.CAUSE_X - opening, border)
		CityTerrain.wall(st, from, to, 1.0, 1.5, 4.0)
	var mesh := st.commit()
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = _material(Color("a6a090"))
	add_child(instance)
	_static_shape(mesh.create_trimesh_shape(), Vector3.ZERO)


func _build_sidewalks(centers: Array[Vector2]) -> void:
	# El dibujo y la colisión salen de la misma malla de cada manzana
	var half := CityGrid.BLOCK_SIZE * 0.5
	var sectors: Dictionary[Vector2i, SurfaceTool] = {}
	for center in centers:
		var key := Vector2i((center / (CityGrid.PITCH * 2.0)).floor())
		if not sectors.has(key):
			var batch := SurfaceTool.new()
			batch.begin(Mesh.PRIMITIVE_TRIANGLES)
			sectors[key] = batch
		var slab := CityTerrain.sidewalk(center, half, CityGrid.SIDEWALK_Y, 0.45, 4.7)
		sectors[key].append_from(slab, 0, Transform3D.IDENTITY)
		_static_shape(slab.create_trimesh_shape(), Vector3.ZERO)
	for key: Vector2i in sectors:
		var sidewalks := MeshInstance3D.new()
		sidewalks.mesh = sectors[key].commit()
		sidewalks.material_override = _material(SIDEWALK)
		sidewalks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sidewalks)


## Altura de la banqueta de una manzana, con los mismos triángulos de CityTerrain.sidewalk
func _losa_y(center: Vector2, p: Vector2) -> float:
	var half := CityGrid.BLOCK_SIZE * 0.5
	var n := ceili(half * 2.0 / 4.7)
	var paso := half * 2.0 / n
	var g := (p - center + Vector2.ONE * half) / paso
	var c := Vector2(clampf(floorf(g.x), 0.0, n - 1), clampf(floorf(g.y), 0.0, n - 1))
	var f := g - c
	var o := center - Vector2.ONE * half + c * paso
	var a := CityGrid.ground_y(o.x, o.y)
	var d := CityGrid.ground_y(o.x + paso, o.y + paso)
	if f.x >= f.y:
		var b := CityGrid.ground_y(o.x + paso, o.y)
		return a + (b - a) * f.x + (d - b) * f.y + CityGrid.SIDEWALK_Y
	var e := CityGrid.ground_y(o.x, o.y + paso)
	return a + (e - a) * f.y + (d - e) * f.x + CityGrid.SIDEWALK_Y


func _sobre_losa(st: SurfaceTool, center: Vector2, lo: Vector2, hi: Vector2, alto: float) -> void:
	var half := CityGrid.BLOCK_SIZE * 0.5
	var paso := half * 2.0 / ceili(half * 2.0 / 4.7)
	# Se corta en las rayas de la losa, así cada triángulo cae entero sobre uno de ella
	var cortes := [[], []]
	for eje in 2:
		var v := lo[eje]
		while v < hi[eje] - 0.001:
			cortes[eje].append(v)
			var k := floorf((v - center[eje] + half) / paso * 2.0 + 0.001) + 1.0
			v = minf(hi[eje], center[eje] - half + k * paso * 0.5)
		cortes[eje].append(hi[eje])
	for i in cortes[0].size() - 1:
		for j in cortes[1].size() - 1:
			var puntos: Array[Vector3] = []
			for q: Vector2 in [Vector2(cortes[0][i], cortes[1][j]), Vector2(cortes[0][i + 1], cortes[1][j]), Vector2(cortes[0][i + 1], cortes[1][j + 1]), Vector2(cortes[0][i], cortes[1][j + 1])]:
				puntos.append(Vector3(q.x, _losa_y(center, q) + alto, q.y))
			var medio := (puntos[0] + puntos[1] + puntos[2] + puntos[3]) * 0.25
			medio.y = maxf(medio.y, _losa_y(center, Vector2(medio.x, medio.z)) + alto)
			for k in 4:
				for v: Vector3 in [puntos[k], puntos[(k + 1) % 4], medio]:
					st.set_normal(CityTerrain.normal_at(v.x, v.z))
					st.set_uv2(Vector2.ZERO)
					st.add_vertex(v)


func _park(center: Vector2) -> void:
	# El pasto y los andadores siguen la losa de la manzana, no el terreno: así ninguna la atraviesa en picos
	var pasto := Vector2.ONE * CityGrid.LAWN_HALF
	_sobre_losa(_surface(Color("6d8a55")), center, center - pasto, center + pasto, 0.03)
	var andador := Vector2(CityGrid.PATH_HALF, CityGrid.LAWN_HALF)
	_sobre_losa(_surface(Color("c9b48f")), center, center - andador, center + andador, 0.045)
	andador = Vector2(andador.y, andador.x)
	_sobre_losa(_surface(Color("c9b48f")), center, center - andador, center + andador, 0.05)
	# Guarnición alrededor del pasto, abierta donde llegan los andadores
	var guarnicion := _surface(Color("bdb6a6"))
	for side: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var across := Vector2(-side.y, side.x)
		for mitad: float in [-1.0, 1.0]:
			var n := 9
			for k in n:
				var p := center + side * CityGrid.LAWN_HALF + across * mitad * lerpf(CityGrid.PATH_HALF, CityGrid.LAWN_HALF + 0.18, float(k) / n)
				var q := center + side * CityGrid.LAWN_HALF + across * mitad * lerpf(CityGrid.PATH_HALF, CityGrid.LAWN_HALF + 0.18, float(k + 1) / n)
				var fuera := side * 0.18
				var alto := func(v: Vector2, y: float) -> Vector3:
					return Vector3(v.x, _losa_y(center, v) + y, v.y)
				var dir := Vector3(side.x, 0, side.y)
				CityTerrain.quad(guarnicion, alto.call(p, 0.14), alto.call(q, 0.14), alto.call(q + fuera, 0.14), alto.call(p + fuera, 0.14), Vector3.UP)
				CityTerrain.quad(guarnicion, alto.call(p + fuera, 0.14), alto.call(q + fuera, 0.14), alto.call(q + fuera, -0.02), alto.call(p + fuera, -0.02), dir)
				CityTerrain.quad(guarnicion, alto.call(p, 0.14), alto.call(q, 0.14), alto.call(q, 0.0), alto.call(p, 0.0), -dir)
	# La fuente, las bancas, los árboles y los juegos los pone CityLandmarks.
	# Dos palmeras altas enmarcan la entrada norte del andador.
	for x: float in [-3.4, 3.4]:
		_palm_bases.append(Vector3(center.x + x, 0.15, center.y - 13.6))


func _populate_sidewalks() -> void:
	var outfit := 0
	var outer: Array[Vector2] = []
	for center in _blocks:
		if center.length() < 40.0:
			for index in range(6):
				_add_pedestrian(center, index, outfit)
				outfit += 1
		else:
			outer.append(center)
	_shuffle(outer)
	var remaining := Ajustes.entero("mapa", "peatones_extra")
	# Repartir parte de la población a lo largo de los paseos sin aumentar el total.
	var walks: Array[PackedVector3Array] = []
	if StreetPlan.ROTONDA in StreetPlan.active:
		var inner := PackedVector3Array()
		for i in 16:
			var p := Vector2(-52,-52) + Vector2.from_angle(TAU*i/16.0) * 17.6
			inner.append(Vector3(p.x,0.0,p.y))
		walks.append(inner)
	if StreetPlan.COAST in StreetPlan.active:
		walks.append(PackedVector3Array([Vector3(327,0,-23),Vector3(328,0,42),Vector3(322,0,42),Vector3(322,0,-23)]))
	if StreetPlan.ARENA in StreetPlan.active:
		walks.append(PackedVector3Array([Vector3(-38,0,232),Vector3(38,0,232),Vector3(38,0,288),Vector3(-38,0,288)]))
	# Plazas y paseos de los barrios con trazo propio
	for walk in StreetPlan.walks:
		var path := PackedVector3Array()
		for at in walk:
			path.append(Vector3(at.x, 0.0, at.y))
		walks.append(path)
	for walk in walks:
		for index in mini(4, remaining):
			var person := Pedestrian.new()
			person.route = _on_sidewalk(walk)
			person.outfit = outfit
			person.start_segment = floori(walk.size() * index * 0.25)
			add_child(person)
			remaining -= 1
			outfit += 1
	for center in outer:
		if remaining <= 0:
			break
		for index in mini(2, remaining):
			_add_pedestrian(center, index * 2 + (outfit % 2), outfit)
			outfit += 1
			remaining -= 1


func release_driver(spot: Vector3, car_position: Vector3) -> void:
	var closest := Vector2.ZERO
	var best := INF
	for center in CityGrid.block_centers():
		var distance := center.distance_squared_to(Vector2(spot.x, spot.z))
		if distance < best:
			best = distance
			closest = center
	var driver := Pedestrian.new()
	var p := Vector2(car_position.x, car_position.z)
	driver.route = Isla.bridge_walk(p) if Isla.on_crossing(p) else _sidewalk_loop(closest)
	driver.outfit = _rng.randi_range(0, 27)
	add_child(driver)
	driver.global_position = spot
	driver.reset_physics_interpolation()
	driver.flee_from(car_position)


func _sidewalk_loop(center: Vector2) -> PackedVector3Array:
	var path := CityGrid.PITCH * 0.5 - CityGrid.CROSSWALK_OFFSET
	return _on_sidewalk(PackedVector3Array([
		Vector3(center.x - path, 0.0, center.y - path),
		Vector3(center.x + path, 0.0, center.y - path),
		Vector3(center.x + path, 0.0, center.y + path),
		Vector3(center.x - path, 0.0, center.y + path),
	]))


## Pone cada punto de una ruta de peatón a 0.15 m sobre el terreno
static func _on_sidewalk(route: PackedVector3Array) -> PackedVector3Array:
	for index in route.size():
		var point := route[index]
		route[index] = Vector3(point.x, CityGrid.ground_y(point.x, point.z) + 0.15, point.z)
	return route


func _add_pedestrian(center: Vector2, index: int, outfit: int) -> void:
	var route := _sidewalk_loop(center)
	var pedestrian := Pedestrian.new()
	pedestrian.route = route
	pedestrian.start_segment = index % 4
	# Algunos recorridos abarcan dos manzanas y cruzan por las franjas pintadas
	if index >= 4 or (center.length() >= 40.0 and outfit % 3 == 0):
		var first := pedestrian.start_segment
		var a := route[first]
		var b := route[(first + 1) % 4]
		var c := route[(first + 2) % 4]
		var d := route[(first + 3) % 4]
		var shift := Vector3(b.x - a.x, 0.0, b.z - a.z).normalized() * CityGrid.PITCH
		var neighbor := center + Vector2(shift.x, shift.z)
		var limit := CityGrid.half_extent()
		if absf(neighbor.x) < limit and absf(neighbor.y) < limit and StreetPlan.zone(neighbor) == StreetPlan.GRID:
			pedestrian.route = _on_sidewalk(PackedVector3Array([a, b, a + shift, b + shift, c + shift, d + shift, c, d]))
			pedestrian.crosswalk_segments = PackedInt32Array([1, 5])
			pedestrian.start_segment = 0
	pedestrian.start_fraction = 0.25 if index < 4 else 0.72
	pedestrian.outfit = outfit
	add_child(pedestrian)


func _spawn_traffic() -> void:
	var candidates: Array[Vector2] = []
	for center in CityGrid.block_centers():
		if not center.is_equal_approx(Vector2(26.0, 26.0)):
			candidates.append(center)
	_shuffle(candidates)
	var count := mini(Ajustes.entero("mapa", "trafico_extra"), candidates.size())
	for index in range(count):
		var route := CityGrid.loop_route(candidates[index])
		if index < StreetPlan.loops.size():
			var ring := StreetPlan.loops[index]
			route.clear()
			for j in range(0, ring.size(), 2 if index == 0 else 1):
				var at := ring[j]
				route.append(CityGrid.lift(Vector3(at.x, 0.05, at.y)))
		var start := _rng.randi_range(0, route.size() - 1)
		# No aparecer sobre un puente: el suelo de abajo es el fondo del dren
		for attempt in route.size():
			var before := route[(start - 1 + route.size()) % route.size()].lerp(route[start], 0.5)
			if CityGrid.deck_y(before.x, before.z) == -INF and StreetLayouts.dren_depth(Vector2(before.x, before.z)) < 0.5:
				break
			start = (start + 1) % route.size()
		var previous := route[(start - 1 + route.size()) % route.size()]
		var direction := (route[start] - previous).normalized()
		var car := CAR_SCENE.instantiate() as DriveableCar
		car.definition = CIVILIAN_CARS[_rng.randi() % CIVILIAN_CARS.size()]
		car.traffic_route = route
		car.route_start_index = start
		# A media recta el terreno puede quedar por encima de la línea entre dos puntos
		var middle := previous.lerp(route[start], 0.5)
		car.transform = Transform3D(Basis(Vector3.UP, atan2(-direction.x, -direction.z)), CityGrid.lift(Vector3(middle.x, 0.3, middle.z)))
		add_child(car)


func _spawn_parked() -> void:
	var count := Ajustes.entero("mapa", "estacionados_extra")
	var lines := CityGrid.roads()
	var half := CityGrid.half_extent()
	var used: Array[Vector3] = []
	var attempts := 0
	while used.size() < count and attempts < count * 25:
		attempts += 1
		var road := lines[_rng.randi() % lines.size()]
		var along := _rng.randf_range(-half + 4.0, half - 4.0)
		var near_crossing := false
		for crossing in lines:
			if absf(along - crossing) < CityGrid.CROSSWALK_OFFSET + 4.5:
				near_crossing = true
				break
		if near_crossing:
			continue
		var side := -1.0 if _rng.randf() < 0.5 else 1.0
		var vertical := _rng.randf() < 0.5
		var spot := Vector3(road + side * 5.9, 0.05, along) if vertical else Vector3(along, 0.05, road + side * 5.9)
		if spot.length() < 75.0 or StreetPlan.zone(Vector2(spot.x, spot.z), -6.0) != StreetPlan.GRID:
			continue
		var crowded := false
		for site: Vector2 in StreetLayouts.DRIVEWAYS:
			var delta := (Vector2(spot.x, spot.z) - site).abs()
			if delta.x < 17.0 and delta.y < 24.0:
				crowded = true
				break
		for other in used:
			if other.distance_to(spot) < 9.0:
				crowded = true
				break
		if crowded:
			continue
		var yaw := 0.0
		if vertical:
			yaw = PI if side < 0.0 else 0.0
		else:
			yaw = -PI * 0.5 if side > 0.0 else PI * 0.5
		var car := CAR_SCENE.instantiate() as DriveableCar
		car.definition = CIVILIAN_CARS[_rng.randi() % CIVILIAN_CARS.size()]
		car.transform = Transform3D(Basis(Vector3.UP, yaw), CityGrid.lift(spot + Vector3.UP * 0.25))
		add_child(car)
		used.append(spot)


## Coches estacionados junto a la orilla de las calles de los barrios con trazo propio
func _spawn_parked_in_districts() -> void:
	var placed: Array[Vector3] = []
	var wanted := mini(24, Ajustes.entero("mapa", "estacionados_extra") / 3)
	var attempts := 0
	while placed.size() < wanted and attempts < wanted * 40:
		attempts += 1
		var index := _rng.randi() % StreetPlan.segments.size()
		if StreetPlan.flags[index] & StreetPlan.GRID_EDGE or not StreetPlan.is_lane(index):
			continue
		var edge := StreetPlan.segments[index]
		var a := Vector2(edge.x, edge.y)
		var b := Vector2(edge.z, edge.w)
		var length := a.distance_to(b)
		if length < 22.0:
			continue
		var along := (b - a) / length
		var side := -1.0 if _rng.randf() < 0.5 else 1.0
		var normal := Vector2(-along.y, along.x) * side
		var at := a + along * _rng.randf_range(9.0, length - 9.0) + normal * (StreetPlan.half_widths[index] - 1.3)
		if Isla.on_crossing(at, 5.0):
			continue
		var spot := Vector3(at.x, 0.05, at.y)
		if spot.length() < 75.0 or StreetPlan.zone(at) == StreetPlan.GRID or StreetLayouts.dren_depth(at) > 0.2:
			continue
		# Lejos de los cruces y de otra calle que pase junto
		if StreetPlan.street_distance(at + normal * 4.0) < StreetPlan.AVENIDA + 0.5:
			continue
		var crowded := false
		for other in placed:
			if other.distance_to(spot) < 9.0:
				crowded = true
				break
		if crowded:
			continue
		var car := CAR_SCENE.instantiate() as DriveableCar
		car.definition = CIVILIAN_CARS[_rng.randi() % CIVILIAN_CARS.size()]
		car.transform = Transform3D(Basis(Vector3.UP, atan2(-along.x * side, -along.y * side)), CityGrid.lift(spot + Vector3.UP * 0.25))
		add_child(car)
		placed.append(spot)


func _spawn_pickups() -> void:
	var health_count := Ajustes.entero("mapa", "botiquines")
	var armor_count := Ajustes.entero("mapa", "chalecos")
	var weapon_count := maxi(0, Ajustes.entero("mapa", "armas_en_mapa"))
	if weapon_count > 0:
		var starter := Pickup.new()
		starter.kind = "subfusil"
		starter.position = CityGrid.lift(Vector3(10.6, 0.15, 14.3))
		add_child(starter)
	var spots: Array[Vector3] = []
	for park in _parks:
		spots.append(Vector3(park.x + 6.0, 0.15, park.y - 6.0))
	for center in _blocks:
		spots.append(Vector3(center.x - 16.8, 0.15, center.y - 16.8))
		spots.append(Vector3(center.x + 16.8, 0.15, center.y + 16.8))
	_shuffle(spots)
	for index in range(mini(spots.size(), health_count + armor_count + maxi(0, weapon_count - 1))):
		var pickup := Pickup.new()
		if index < health_count:
			pickup.kind = "vida"
		elif index < health_count + armor_count:
			pickup.kind = "blindaje"
		else:
			pickup.kind = ["subfusil", "escopeta", "rifle", "municion"][(index - health_count - armor_count) % 4]
		pickup.position = CityGrid.lift(spots[index])
		add_child(pickup)


func _shuffle(items: Array) -> void:
	for index in range(items.size() - 1, 0, -1):
		var other := _rng.randi_range(0, index)
		var swap: Variant = items[index]
		items[index] = items[other]
		items[other] = swap


func _solid_box(size: Vector3, center: Vector3, color: Color) -> void:
	_box(size, center, color)
	_box_collider(size, center)


func _box_collider(size: Vector3, center: Vector3) -> void:
	if not _solid_boxes.has(size):
		var shape := BoxShape3D.new()
		shape.size = size
		_solid_boxes[size] = shape
	_static_shape(_solid_boxes[size], center)


func _static_shape(shape: Shape3D, center: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = center
	add_child(body)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)


func _box(size: Vector3, center: Vector3, color: Color, angles: Vector3 = Vector3.ZERO) -> void:
	if not _instances.has(color):
		_instances[color] = []
	var placement := Transform3D(Basis.from_euler(angles) * Basis.from_scale(size), center)
	_instances[color].append(placement)


func _flush_geometry() -> void:
	var unit_box := BoxMesh.new()
	for color: Color in _instances:
		var placements: Array = _instances[color]
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = unit_box
		batch.instance_count = placements.size()
		for index in placements.size():
			batch.set_instance_transform(index, placements[index])
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = batch
		instance.material_override = _material(color)
		if color == ASPHALT or color == Color("b6a38a") or color == Color("eee9da"):
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(instance)
	_instances.clear()


func _material(color: Color) -> ShaderMaterial:
	if not _materials.has(color):
		var material := ShaderMaterial.new()
		material.shader = SURFACE_SHADER
		material.set_shader_parameter("base_color", color)
		material.set_shader_parameter("asphalt", color == ASPHALT)
		if color == ASPHALT:
			_paving(material, 7.5, preload("res://assets/city/coast/worn_asphalt_diff_4k.jpg"))
			material.set_shader_parameter("road_pitch", CityGrid.PITCH)
			material.set_shader_parameter("city_limit", CityGrid.half_extent())
			material.set_shader_parameter("road_half", CityGrid.ROAD_HALF)
			material.set_shader_parameter("crosswalk_offset", CityGrid.CROSSWALK_OFFSET)
		elif color == SIDEWALK:
			_paving(material, 4.5, preload("res://assets/city/coast/concrete_pavement_02_diff_4k.jpg"))
			material.set_shader_parameter("sidewalk", true)
		elif color == PATIO or color == PASEO:
			_paving(material, 4.5, preload("res://assets/city/coast/concrete_pavement_02_diff_4k.jpg"))
		elif color == Color("6d8a55"):
			_paving(material, 5.0, preload("res://assets/city/coast/grass_ground_diff_1k.jpg"), preload("res://assets/city/coast/grass_ground_nor_gl_1k.jpg"))
			material.set_shader_parameter("tinte", Vector3(0.68, 0.96, 0.5))
		elif color == Color("c9b48f") or color == Color("b6a38a"):
			_paving(material, 6.0, preload("res://assets/city/coast/sandy_gravel_diff_1k.jpg"))
		if (color == ASPHALT or color == SIDEWALK) and Ajustes.valor("mapa", "colonial"):
			ColonialMundo.vestir_suelo(material)
		_materials[color] = material
	return _materials[color]


func _paving(material: ShaderMaterial, meters: float, albedo: Texture2D, relief: Texture2D = null) -> void:
	material.set_shader_parameter("tile_meters", meters)
	material.set_shader_parameter("paving", albedo)
	material.set_shader_parameter("relief", relief)


# La textura base ya está en el material. Se incorpora un mapa por vez y solo
# se obtiene el recurso cuando está listo, sin bloquear el hilo de la escena.
static func _load_paving_detail(tree: SceneTree, road: ShaderMaterial, sidewalk: ShaderMaterial) -> void:
	var maps := [
		[road, "relief", "res://assets/city/coast/worn_asphalt_nor_gl_4k.jpg"],
		[sidewalk, "relief", "res://assets/city/coast/concrete_pavement_02_nor_gl_4k.jpg"],
		[road, "matte", "res://assets/city/coast/worn_asphalt_rough_2k.jpg"],
		[sidewalk, "matte", "res://assets/city/coast/concrete_pavement_02_rough_2k.jpg"],
	]
	for entry: Array in maps:
		var path: String = entry[2]
		if ResourceLoader.load_threaded_request(path, "Texture2D") != OK:
			push_warning("No se pudo solicitar " + path)
			continue
		await tree.process_frame
		while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await tree.process_frame
		var texture := ResourceLoader.load_threaded_get(path) as Texture2D
		if texture != null:
			var material: ShaderMaterial = entry[0]
			material.set_shader_parameter(entry[1], texture)
		else:
			push_warning("No se pudo cargar " + path)


## Raya los cajones de los estacionados. Isla Brasa manda los suyos cuando termina de armarse
func _mark_parking(only: Array[Node] = []) -> void:
	for node in (only if not only.is_empty() else get_tree().get_nodes_in_group("driveable_cars")):
		var car := node as DriveableCar
		if not car.traffic_route.is_empty() or car.police_kind != "":
			continue
		var spot := car.global_position
		var basis := car.global_basis
		var size := car.definition.collision_size
		# Las rayas se inclinan con la calle para no hundirse en la pendiente
		var slope := Basis(Quaternion(Vector3.UP, CityTerrain.normal_at(spot.x, spot.z)))
		var angles := (slope * Basis(Vector3.UP, car.rotation.y)).get_euler()
		for end: float in [-1.0, 1.0]:
			var center := spot + basis.z * end * (size.z * 0.5 + 0.6)
			center.y = CityGrid.ground_y(center.x, center.z) + 0.053
			_box(Vector3(2.25, 0.015, 0.08), center, Color("eee9da"), angles)
		var edge := spot + basis.x * -1.15
		edge.y = CityGrid.ground_y(edge.x, edge.z) + 0.053
		_box(Vector3(0.08, 0.015, size.z + 1.2), edge, Color("eee9da"), angles)
	_flush_geometry()
