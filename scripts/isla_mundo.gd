extends Node3D

## Construye Isla Plata, el estrecho y sus dos puentes (ver scripts/isla.gd).
## Cada barrio tiene su propio material: el distrito es de ladrillo y piedra con torres de
## oficinas, Los Almacenes son bodegas de ladrillo oscuro frente a los muelles, Las Terrazas
## son casas de colores que rodean el cerro a tres niveles y el Cerro del Mirador es bosque
## con el observatorio en la cumbre y el faro en el acantilado.

const JuntaLejos := preload("res://scripts/junta_lejos.gd")
const TERRAIN_SHADER: Shader = preload("res://shaders/isla_terreno.gdshader")
const SEA_SHADER: Shader = preload("res://shaders/isla_mar.gdshader")
const TRIPLANAR: Shader = preload("res://shaders/isla_triplanar.gdshader")
const Horneado := preload("res://scripts/horneado.gd")
const CAR_SCENE: PackedScene = preload("res://scenes/car.tscn")
const EDIFICIOS := "res://assets/isla/edificios/"
const ARBOLES := "res://assets/isla/arboles/"
const SECTOR := 104.0
const ISLAND_NAV_X := 780.0

const STREET_TREES := ["CherryBlossom_1", "CherryBlossom_2", "CherryBlossom_3", "Birch_1", "Birch_2", "Birch_3", "Birch_4"]
const FOREST := ["CommonTree_1", "CommonTree_2", "CommonTree_3", "CommonTree_4", "CommonTree_5", "GiantPine_1",
	"GiantPine_2", "GiantPine_3", "Pine_1", "Pine_2", "Pine_3", "Pine_4", "TwistedTree_1", "TwistedTree_3"]
const BUSHES := ["Bush_Common", "Bush_Common_Flowers", "Bush_Large", "Bush_Large_Flowers", "Fern_1"]
const ROCKS := ["Rock_Big_1", "Rock_Big_2", "Rock_Medium_1", "Rock_Medium_2", "Rock_Medium_3"]

var _plata := preload("res://scripts/plata.gd").new()
var _costa := preload("res://scripts/plata_costa.gd").new(_plata)
var _rng := RandomNumberGenerator.new()
var _meshes := {}
var _batches := {}  # [sector, key] -> [mesh, Array[Transform3D], rango, sombra]
var _shapes := {}
var _body: StaticBody3D
var _textures := {}
## Plantas ocupadas, para no encimar edificios ni árboles: [centro, radio]
var _taken: Array[Array] = []


func build() -> void:
	_rng.seed = 2412
	_body = StaticBody3D.new()
	_body.name = "IslaSolida"
	add_child(_body)
	_terrain()
	_sea()
	_skirt()
	for z: float in Isla.BRIDGE_ROWS:
		_bridge(z)
	_plata.name = "Plata"
	add_child(_plata)
	preload("res://scripts/plata_distrito.gd").new(_plata).build()
	_costa.build()
	# Reservas previas a la distribución de naves, árboles y mobiliario.
	for p: Vector2 in [Vector2(953, -211), Vector2(970, -211), Vector2(987, -211)]:
		_take(p, 15)
	for p: Vector2 in [Vector2(959, 151), Vector2(1000, 153), Vector2(1064, 240)]:
		_take(p, 24)
	_take(Vector2(1034, -8), 20)
	for z in range(-25, 90, 10):
		_take(Vector2(830, z), 15)
	_district()
	_docks()
	_terraces()
	_parks()
	_malecon()
	_summit()
	_lighthouse()
	_beach()
	_boats()
	_nature()
	_lamps()
	_signs()
	_plata.finish()
	_commit()
	var navigation := CityNavigation.new()
	navigation.name = "NavegacionIsla"
	navigation.bounds = AABB(Vector3(ISLAND_NAV_X, Isla.SEA_Y - 0.4, -330.0), Vector3(700.0, 140.0, 660.0))
	add_child(navigation)
	call_deferred("_spawn_life")


# --- Vida: tráfico, estacionados, peatones y el agua ----------------------------------------

const CIVILIAN_CARS: Array[VehicleDefinition] = [
	preload("res://assets/vehicles/blue-sedan-car.tres"),
	preload("res://assets/vehicles/brown-hatchback-car.tres"),
	preload("res://assets/vehicles/compact-cargo-van.tres"),
	preload("res://assets/vehicles/yellow-taxi-cab.tres"),
]
var _water_check := 0.0


func _spawn_life() -> void:
	var world := get_parent()
	_plata.park(world)
	# Uno o dos coches por recorrido, repartidos a lo largo de la ruta
	for index in Isla.traffic.size():
		var ring: PackedVector2Array = Isla.traffic[index]
		var route := PackedVector3Array()
		for at in ring:
			route.append(CityGrid.lift(Vector3(at.x, 0.05, at.y)))
		var count := 2 if index in [0, 1, 4] else 1
		for k in count:
			var start := (ring.size() * (k * 2 + 1)) / (count * 2)
			var previous := route[(start - 1 + route.size()) % route.size()]
			var direction := (route[start] - previous)
			direction.y = 0.0
			direction = direction.normalized()
			var middle := previous.lerp(route[start], 0.5)
			var car := CAR_SCENE.instantiate() as DriveableCar
			car.definition = CIVILIAN_CARS[(index + k) % CIVILIAN_CARS.size()]
			if index == Isla.traffic.size() - 1:
				car.definition = preload("res://assets/vehicles/cobre_gt.tres")
			elif index == 2 or index == 3:
				car.definition = preload("res://assets/vehicles/grand-tourer.tres") if index == 2 else preload("res://assets/vehicles/muscle-coupe.tres")
			car.traffic_route = route
			car.route_start_index = start
			car.transform = Transform3D(Basis(Vector3.UP, atan2(-direction.x, -direction.z)), CityGrid.lift(Vector3(middle.x, 0.3, middle.z)))
			world.add_child(car)
	# Coches estacionados junto a la banqueta del distrito
	var parked := 0
	for i in Isla.DISTRICT_X.size():
		for j in Isla.DISTRICT_Z.size() - 1:
			if (i + j) % 2 == 1:
				continue
			var x: float = Isla.DISTRICT_X[i]
			var z := lerpf(Isla.DISTRICT_Z[j], Isla.DISTRICT_Z[j + 1], 0.35 + 0.3 * float(j % 2))
			var side := -1.0 if j % 2 == 0 else 1.0
			var spot := Vector3(x + side * 5.6, 0.3, z)
			var car := CAR_SCENE.instantiate() as DriveableCar
			car.definition = CIVILIAN_CARS[(parked * 3 + 1) % CIVILIAN_CARS.size()]
			car.transform = Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), CityGrid.lift(spot))
			world.add_child(car)
			parked += 1
	# Peatones en las banquetas
	var outfit := 3
	for row: float in Isla.BRIDGE_ROWS:
		for side: float in [-1.0, 1.0]:
			var walker := Pedestrian.new()
			walker.route = Isla.bridge_walk(Vector2(Isla.BRIDGE_START.x, row + side))
			walker.outfit = outfit
			walker.start_segment = int(walker.route.size() * (0.18 if side < 0 else 0.68))
			world.add_child(walker)
			outfit += 1
	for walk in Isla.walks:
		var route := PackedVector3Array()
		for at in walk:
			route.append(Vector3(at.x, CityGrid.ground_y(at.x, at.y) + 0.15, at.y))
		for k in 2:
			var person := Pedestrian.new()
			person.route = route
			person.outfit = outfit
			person.start_segment = (k * walk.size()) / 2 % walk.size()
			person.start_fraction = 0.3 + 0.4 * k
			world.add_child(person)
			outfit += 1


## Un coche que cae al agua se hunde y se pierde. El jugador nada (nado.gd)
## Barcos que se mecen con el oleaje: [nodo, transformación de reposo, fase, amplitud]
var _floating: Array[Array] = []


func _float(mesh: Mesh, rest: Transform3D, draw: float, sway: float) -> void:
	var boat := MeshInstance3D.new()
	boat.mesh = mesh
	boat.transform = rest
	boat.visibility_range_end = draw
	boat.set_meta("mece", true)
	add_child(boat)
	_floating.append([boat, rest, rest.origin.x * 0.37 + rest.origin.z * 0.11, sway])


func _process(_delta: float) -> void:
	if _floating.is_empty():
		return
	var t := Time.get_ticks_msec() * 0.001
	var camera := get_viewport().get_camera_3d()
	for item: Array in _floating:
		var boat: MeshInstance3D = item[0]
		var rest: Transform3D = item[1]
		# Solo se mecen los que están cerca; de lejos no se nota
		if camera != null and camera.global_position.distance_squared_to(rest.origin) > 250000.0:
			continue
		var phase: float = item[2]
		var sway: float = item[3]
		var heave := sin(t * 1.1 + phase) * 0.14 * sway
		var roll := sin(t * 0.9 + phase * 1.7) * 0.045 * sway
		var pitch := sin(t * 0.7 + phase * 0.6) * 0.025 * sway
		var tilt := Basis(Vector3.FORWARD, roll) * Basis(Vector3.RIGHT, pitch)
		boat.transform = Transform3D(tilt * rest.basis, rest.origin + Vector3(0, heave, 0))


## Con dos islas cargadas, el tráfico y los peatones que ya no se dibujan se
## congelan: nadie los ve y cada coche gastaba física y su piloto automático en cada cuadro.
const FREEZE_CARS := 500.0
## La gente se deja de dibujar a 150 m (Pedestrian.MODEL_RANGE)
const FREEZE_PEOPLE := 175.0
var _freeze_check := 0.0


func _freeze_far(camera: Vector3) -> void:
	for node in get_tree().get_nodes_in_group("driveable_cars"):
		var car := node as DriveableCar
		if car == null or car.is_player_driven or car.police_kind != "" or car.is_destroyed:
			if car != null and car.process_mode == Node.PROCESS_MODE_DISABLED:
				car.process_mode = Node.PROCESS_MODE_INHERIT
			continue
		var far := Vector2(car.global_position.x - camera.x, car.global_position.z - camera.z).length()
		if car.process_mode == Node.PROCESS_MODE_DISABLED:
			if far < FREEZE_CARS - 15.0:
				car.process_mode = Node.PROCESS_MODE_INHERIT
				car.visible = true
		elif far > FREEZE_CARS:
			car.process_mode = Node.PROCESS_MODE_DISABLED
			car.visible = false
		elif not car.is_physics_processing() and not car.velocity.is_zero_approx():
			car.wake()
	for node in get_tree().get_nodes_in_group("pedestrians"):
		var person := node as Node3D
		if person == null:
			continue
		var far := Vector2(person.global_position.x - camera.x, person.global_position.z - camera.z).length()
		if person.process_mode == Node.PROCESS_MODE_DISABLED:
			if far < FREEZE_PEOPLE - 12.0:
				person.process_mode = Node.PROCESS_MODE_INHERIT
				person.visible = true
		elif far > FREEZE_PEOPLE:
			person.process_mode = Node.PROCESS_MODE_DISABLED
			person.visible = false


func _physics_process(delta: float) -> void:
	_freeze_check -= delta
	if _freeze_check <= 0.0:
		_freeze_check = 0.5
		var view := get_viewport().get_camera_3d()
		if view != null:
			_freeze_far(view.global_position)
	_water_check -= delta
	if _water_check > 0.0:
		return
	_water_check = 0.25
	for node in get_tree().get_nodes_in_group("driveable_cars"):
		var car := node as DriveableCar
		if car == null or car.is_destroyed:
			continue
		if car.global_position.y < Isla.water_y(Vector2(car.global_position.x, car.global_position.z)) - 0.9:
			car.hundir()


# --- Utilidades ---------------------------------------------------------------------------

func _tex(path: String) -> Texture2D:
	if not _textures.has(path):
		_textures[path] = load(path)
	return _textures[path]


func _triplanar(path: String, meters: float, rough := 0.85) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TRIPLANAR
	m.set_shader_parameter("surface_tex", _tex(path))
	m.set_shader_parameter("tile_meters", meters)
	m.set_shader_parameter("roughness_value", rough)
	return m


## Junta las mallas de una escena importada en una sola, con una superficie por material
func _mesh(path: String) -> ArrayMesh:
	if _meshes.has(path):
		return _meshes[path]
	var scene := load(path) as PackedScene
	if scene == null:
		push_warning("No se pudo cargar " + path)
		_meshes[path] = null
		return null
	var root := scene.instantiate()
	var tools := {}
	var order := []
	for node: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var xform := Transform3D.IDENTITY
		var walk: Node = node
		while walk != null and walk != root.get_parent():
			if walk is Node3D:
				xform = (walk as Node3D).transform * xform
			walk = walk.get_parent()
		var mesh := node.mesh
		for s in mesh.get_surface_count():
			var source := node.get_active_material(s)
			if source != null and source.resource_name in IslaFachadas.HIDDEN:
				continue
			var material := IslaFachadas.material(source, Color.WHITE) if source != null else null
			if not tools.has(material):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[material] = st
				order.append(material)
			(tools[material] as SurfaceTool).append_from(mesh, s, xform)
	var merged := ArrayMesh.new()
	for material: Material in order:
		var st: SurfaceTool = tools[material]
		st.index()
		st.commit(merged)
		merged.surface_set_material(merged.get_surface_count() - 1, material)
	root.free()
	if path.begins_with(EDIFICIOS):
		merged = IslaFachadas.with_lods(merged)
	_meshes[path] = merged
	return merged


func _place(key: String, mesh: Mesh, xform: Transform3D, draw := 160.0, shadow := true) -> void:
	if mesh == null:
		return
	# Los edificios armados con piezas comparten materiales: se juntan en una malla por sector
	# Las oficinas, más altas y con más marcos, van aparte con niveles de detalle
	if key.begins_with("casa") or key.begins_with("hotel") or key.begins_with("bodega"):
		_merge(mesh, xform, draw)
		return
	var sector := Vector2i(floori(xform.origin.x / SECTOR), floori(xform.origin.z / SECTOR))
	var id := [sector, key]
	var box := mesh.get_aabb()
	# Los edificios de piezas ya los registra _building con su malla
	if not (key.begins_with("oficina") or key.begins_with("bodega")):
		registry.append({"tipo": "objeto", "nombre": key, "p": Vector2(xform.origin.x, xform.origin.z),
			"r": maxf(box.size.x, box.size.z) * 0.5 * xform.basis.get_scale().x, "y": xform.origin.y, "base": (xform * box.position).y})
	if not _batches.has(id):
		_batches[id] = [mesh, [], draw, shadow]
	(_batches[id][1] as Array).append(xform)


var _merged := {}  # [sector, rango] -> {material: SurfaceTool}


func _merge(mesh: Mesh, xform: Transform3D, draw: float) -> void:
	var sector := Vector2i(floori(xform.origin.x / SECTOR), floori(xform.origin.z / SECTOR))
	var id := [sector, draw]
	if not _merged.has(id):
		_merged[id] = {}
	var tools: Dictionary = _merged[id]
	for s in mesh.get_surface_count():
		var material := mesh.surface_get_material(s)
		if not tools.has(material):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			tools[material] = st
		(tools[material] as SurfaceTool).append_from(mesh, s, xform)


var _sector_bodies := {}


func _solid(size: Vector3, xform: Transform3D) -> void:
	var rounded := size.snapped(Vector3.ONE * 0.1)
	if not _shapes.has(rounded):
		var shape := BoxShape3D.new()
		shape.size = rounded
		_shapes[rounded] = shape
	var collider := CollisionShape3D.new()
	collider.shape = _shapes[rounded]
	collider.transform = xform
	# Un cuerpo por sector: con cientos de casas un solo cuerpo excede lo que Jolt admite
	var sector := Vector2i(floori(xform.origin.x / SECTOR), floori(xform.origin.z / SECTOR))
	if not _sector_bodies.has(sector):
		var body := StaticBody3D.new()
		body.name = "IslaSolida_%d_%d" % [sector.x + 100, sector.y + 100]
		add_child(body)
		_sector_bodies[sector] = body
	(_sector_bodies[sector] as StaticBody3D).add_child(collider)


func _free(p: Vector2, radius: float) -> bool:
	for item: Array in _taken:
		if p.distance_to(item[0]) < radius + float(item[1]):
			return false
	return true


func _free_until(p: Vector2, radius: float, count: int) -> bool:
	for i in mini(count, _taken.size()):
		var item: Array = _taken[i]
		if p.distance_to(item[0]) < radius + float(item[1]):
			return false
	return true


func _take(p: Vector2, radius: float) -> void:
	_taken.append([p, radius])


func _on_ground(p: Vector2, sink := 0.0) -> Vector3:
	return Vector3(p.x, CityGrid.ground_y(p.x, p.y) - sink, p.y)


## Coloca un edificio con el frente hacia `facing` y la planta centrada en p.
## Devuelve la media planta en el sistema del lote (x a lo largo de la calle, z de fondo).
func _building(key: String, mesh: Mesh, p: Vector2, facing: float, draw: float, front_base := false) -> Vector2:
	if mesh == null:
		return Vector2.ZERO
	var box := mesh.get_aabb()
	var center := box.get_center()
	var basis := Basis(Vector3.UP, facing)
	# El piso del lote toma la cota más baja de sus esquinas y el zócalo cubre la diferencia
	var half := Vector2(box.size.x, box.size.z) * 0.5
	var low := INF
	var high := -INF
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var world := basis * Vector3(corner.x * half.x, 0.0, corner.y * half.y)
		var y := CityGrid.ground_y(p.x + world.x, p.y + world.z)
		low = minf(low, y)
		high = maxf(high, y)
	if front_base:
		# En la ladera la planta baja queda a nivel de la banqueta y el zócalo baja hasta el suelo
		var front := basis * Vector3(0.0, 0.0, half.y + 1.0)
		low = CityGrid.ground_y(p.x + front.x, p.y + front.z)
	var origin := Vector3(p.x, low - box.position.y, p.y) - basis * Vector3(center.x, 0.0, center.z)
	if _hits_road(mesh, Transform3D(basis, origin)):
		return Vector2.ZERO
	_place(key, mesh, Transform3D(basis, origin), draw)
	# Zócalo de piedra donde el terreno baje del piso en cualquier punto del perímetro,
	# no solo en las esquinas: así ninguna orilla queda en el aire
	var lowest := low
	for i in 4:
		var c0 := Vector2([-1, 1, 1, -1][i] * half.x, [-1, -1, 1, 1][i] * half.y)
		var c1 := Vector2([-1, 1, 1, -1][(i + 1) % 4] * half.x, [-1, -1, 1, 1][(i + 1) % 4] * half.y)
		for k in 8:
			var q := c0.lerp(c1, k / 8.0)
			var world := basis * Vector3(q.x, 0.0, q.y)
			lowest = minf(lowest, CityGrid.ground_y(p.x + world.x, p.y + world.z))
	var plinth := lowest < low - 0.1
	if plinth:
		_plinth(p, half, facing, low, high)
	registry.append({"tipo": "edificio", "nombre": key, "xform": Transform3D(basis, origin), "mesh": mesh,
		"planta": Transform3D(basis, Vector3(p.x, low, p.y)), "w": half.x * 2.0, "d": half.y * 2.0, "zocalo": plinth})
	_solid(Vector3(box.size.x, box.size.y, box.size.z), Transform3D(basis, Vector3(p.x, low + box.size.y * 0.5, p.y)))
	if box.size.y > 14.0:
		var occluder := OccluderInstance3D.new()
		var shape := BoxOccluder3D.new()
		shape.size = Vector3(box.size.x - 1.0, box.size.y - 1.0, box.size.z - 1.0)
		occluder.occluder = shape
		occluder.transform = Transform3D(basis, Vector3(p.x, low + box.size.y * 0.5, p.y))
		add_child(occluder)
	_take(p, maxf(half.x, half.y))
	return half


## Edificio armado por IslaTaller para su lote. `p` es el centro de la planta y el frente mira
## hacia `facing`. El piso queda `lift` metros arriba del suelo frente a la puerta; cimientos,
## escalones y porches los arma el taller bajando hasta el terreno de este lote.
func _lot(key: String, p: Vector2, facing: float, w: float, d: float, lift: float, maker: Callable, draw: float) -> float:
	var basis := Basis(Vector3.UP, facing)
	var front := basis * Vector3(0, 0, d * 0.5)
	var door := Vector2(p.x + front.x + basis.z.x * 1.2, p.y + front.z + basis.z.z * 1.2)
	var floor_y := CityGrid.ground_y(door.x, door.y) + lift
	var origin := Vector3(p.x + front.x, floor_y, p.y + front.z)
	var xform := Transform3D(basis, origin)
	var suelo := func(x: float, z: float) -> float:
		var at := xform * Vector3(x, 0.0, z)
		return CityGrid.ground_y(at.x, at.z) - floor_y
	var mesh: ArrayMesh = maker.call(suelo)
	if mesh == null or _hits_road(mesh, xform):
		return floor_y
	_merge(mesh, xform, draw)
	var box := mesh.get_aabb()
	var height := box.end.y
	_solid(Vector3(w, height + 2.0, d), Transform3D(basis, xform * Vector3(0, height * 0.5 - 1.0, -d * 0.5)))
	if height > 14.0:
		var occluder := OccluderInstance3D.new()
		var shape := BoxOccluder3D.new()
		shape.size = Vector3(w - 1.0, height - 1.0, d - 1.0)
		occluder.occluder = shape
		occluder.transform = Transform3D(basis, xform * Vector3(0, height * 0.5, -d * 0.5))
		add_child(occluder)
	_take(p, maxf(w, d) * 0.5)
	registry.append({"tipo": "taller", "nombre": key, "xform": xform, "mesh": mesh,
		"planta": Transform3D(basis, Vector3(p.x, floor_y, p.y)), "w": w, "d": d, "zocalo": true})
	return floor_y


## Cuántos vértices bajos de un modelo caen sobre una calzada. Un edificio, su escalinata
## o su porche no pueden pisar el arroyo vehicular; si lo hacen, ese lote se deja vacío.
func _hits_road(mesh: Mesh, xform: Transform3D) -> bool:
	for s in mesh.get_surface_count():
		var vs: PackedVector3Array = mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
		for v in vs:
			if v.y > 5.0:
				continue
			var w := xform * v
			if StreetPlan.street_distance(Vector2(w.x, w.z)) < 7.0:
				return true
	return false


var _plinths: SurfaceTool
## Lo que se colocó, para el barrido de _perf/isla_barrido.gd. Los edificios guardan su malla
## y su transformación; los objetos sueltos su centro y su radio.
var registry: Array = []


func _plinth(p: Vector2, half: Vector2, facing: float, low: float, high: float) -> void:
	if _plinths == null:
		_plinths = SurfaceTool.new()
		_plinths.begin(Mesh.PRIMITIVE_TRIANGLES)
	var basis := Basis(Vector3.UP, facing)
	var corners: Array[Vector3] = []
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		corners.append(basis * Vector3(c.x * (half.x + 0.3), 0.0, c.y * (half.y + 0.3)) + Vector3(p.x, 0.0, p.y))
	for i in 4:
		var a := corners[i]
		var b := corners[(i + 1) % 4]
		var out := ((a + b) * 0.5 - Vector3(p.x, 0.0, p.y)).normalized()
		var steps := maxi(1, ceili(a.distance_to(b) / 1.5))
		for k in steps:
			var u := a.lerp(b, float(k) / steps)
			var v := a.lerp(b, float(k + 1) / steps)
			var yu := minf(CityGrid.ground_y(u.x, u.z), CityGrid.ground_y(v.x, v.z)) - 0.5
			CityTerrain.quad(_plinths, Vector3(u.x, yu, u.z), Vector3(v.x, yu, v.z), Vector3(v.x, low + 0.05, v.z), Vector3(u.x, low + 0.05, u.z), out)


# --- Terreno ------------------------------------------------------------------------------

func _terrain_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TERRAIN_SHADER
	m.set_shader_parameter("asphalt", _tex(EDIFICIOS + "T_Concrete_Asphalt_BaseColor.png"))
	m.set_shader_parameter("concrete", _tex(EDIFICIOS + "T_Concrete_BaseColor.png"))
	m.set_shader_parameter("grass", _tex("res://assets/city/coast/grass_ground_diff_1k.jpg"))
	m.set_shader_parameter("grass_relief", _tex("res://assets/city/coast/grass_ground_nor_gl_1k.jpg"))
	m.set_shader_parameter("sand", _tex("res://assets/city/coast/sandy_gravel_diff_1k.jpg"))
	m.set_shader_parameter("rock", _tex(ARBOLES + "Rocks_Diffuse.png"))
	m.set_shader_parameter("sea_level", Isla.SEA_Y)
	m.set_shader_parameter("district_z", PackedFloat32Array(Isla.DISTRICT_Z))
	return m


func _terrain() -> void:
	var heights := Isla.heights()
	var count := Isla.cache_count()
	var cell := Isla.CACHE_CELL
	var origin := Isla.BOUNDS.position
	# Colisión: la misma cuadrícula que la altura horneada
	var data := PackedFloat32Array()
	data.resize(heights.size())
	for i in heights.size():
		data[i] = (heights[i] + CityTerrain.COLLISION_LIFT) / cell
	var shape := HeightMapShape3D.new()
	shape.map_width = count.x
	shape.map_depth = count.y
	shape.map_data = data
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.scale = Vector3.ONE * cell
	collider.position = Vector3(origin.x + (count.x - 1) * cell * 0.5, 0.0, origin.y + (count.y - 1) * cell * 0.5)
	_body.add_child(collider)
	var material := _terrain_material()
	var sector := roundi(SECTOR / cell)
	var city := CityGrid.border() + 2.0
	var pedazos: Array[MeshInstance3D] = []
	for row in range(0, count.y - 1, sector):
		for col in range(0, count.x - 1, sector):
			var cells := Vector2i(mini(sector, count.x - 1 - col), mini(sector, count.y - 1 - row))
			var mesh := _terrain_sector(heights, count, Vector2i(col, row), cells, city)
			if mesh == null:
				continue
			var tile := MeshInstance3D.new()
			tile.mesh = mesh
			tile.material_override = material
			tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(tile)
			pedazos.append(tile)
	JuntaLejos.suelos(self, pedazos, 420.0, 600.0)


func _terrain_sector(heights: PackedFloat32Array, count: Vector2i, start: Vector2i, cells: Vector2i, city: float) -> ArrayMesh:
	var cell := Isla.CACHE_CELL
	var origin := Isla.BOUNDS.position
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var roads := PackedVector2Array()
	var indices := PackedInt32Array()
	var width := cells.x + 1
	var deep := Isla.SEA_Y - 2.5
	for row in cells.y + 1:
		var rz := start.y + row
		for col in width:
			var cx := start.x + col
			var x := origin.x + cx * cell
			var z := origin.y + rz * cell
			var i := rz * count.x + cx
			var dx := heights[i + 1] - heights[i - 1] if cx > 0 and cx < count.x - 1 else 0.0
			var dz := heights[i + count.x] - heights[i - count.x] if rz > 0 and rz < count.y - 1 else 0.0
			vertices.append(Vector3(x, heights[i] + CityTerrain.COLLISION_LIFT, z))
			normals.append(Vector3(-dx, 2.0 * cell, -dz).normalized())
			var p := Vector2(x, z)
			var area := Isla.zone(p)
			var kind := 16 if Isla.park(p) else maxi(area, 0)
			roads.append(Vector2(StreetPlan.street_distance(p) if area >= 0 else 16.0, float(kind)))
			if row == cells.y or col == cells.x:
				continue
			# La ciudad ya tiene su propio suelo y el fondo hondo no se ve bajo el agua
			if x < city and absf(z) < city:
				continue
			var a := row * width + col
			if heights[i] < deep and heights[i + 1] < deep and heights[i + count.x] < deep and heights[i + count.x + 1] < deep:
				continue
			indices.append_array([a, a + 1, a + width, a + 1, a + width + 1, a + width])
	if indices.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV2] = roads
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Talud de roca y arena alrededor de la ciudad, del muro al fondo del mar
func _skirt() -> void:
	var b := CityGrid.border()
	var cell := 4.0
	var costa := Costa.activa()
	var reach := b + (152.0 if costa else 84.0)
	var count := ceili(reach * 2.0 / cell) + 1
	var levels := {}
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var inner := b + 1.5
	for row in count - 1:
		for col in count - 1:
			var x0 := -reach + col * cell
			var z0 := -reach + row * cell
			var mid := Vector2(x0 + cell * 0.5, z0 + cell * 0.5)
			if maxf(absf(mid.x), absf(mid.y)) < inner:
				continue
			if Isla.contains(mid) and mid.x > Isla.BOUNDS.position.x + cell:
				continue
			# La tierra nueva dibuja el suyo
			if Ensanche.contains(mid) and maxf(-mid.x, -mid.y) > b + 2.0:
				continue
			# Isla Brasa dibuja su propio suelo desde el muro sur
			if Volcan.contains(mid) and mid.y > b + 2.0:
				continue
			var corners: Array[Vector3] = []
			for c: Vector2 in [Vector2(0, 0), Vector2(cell, 0), Vector2(cell, cell), Vector2(0, cell)]:
				var x := x0 + c.x
				var z := z0 + c.y
				var key := Vector2i(roundi(x * 4.0), roundi(z * 4.0))
				if not levels.has(key):
					levels[key] = CityGrid.ground_y(x, z)
				corners.append(Vector3(x, levels[key], z))
			if minf(corners[0].y, corners[1].y) < Isla.SEA_Y - 3.0 and minf(corners[2].y, corners[3].y) < Isla.SEA_Y - 3.0 and maxf(maxf(corners[0].y, corners[1].y), maxf(corners[2].y, corners[3].y)) < Isla.SEA_Y - 3.0:
				continue
			for index: int in [0, 1, 2, 0, 2, 3]:
				var v := corners[index]
				st.set_normal(CityTerrain.normal_at(v.x, v.z))
				st.set_uv2(Vector2(16.0, 0.0))
				st.add_vertex(v)
	var tile := MeshInstance3D.new()
	tile.mesh = st.commit()
	tile.material_override = _terrain_material()
	tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tile)
	if costa:
		# A las puntas se sale a pie y en coche
		var piso := CollisionShape3D.new()
		piso.shape = tile.mesh.create_trimesh_shape()
		_body.add_child(piso)


func _sea() -> void:
	var region := Rect2(-560, -560, 2120, 1120)
	if Volcan.enabled:
		region = region.merge(Volcan.BOUNDS)
	if Cardenillo.enabled:
		region = region.merge(Cardenillo.BOUNDS)
	if Ensanche.enabled:
		region = region.merge(Ensanche.BOUNDS)
	if GranPlata.enabled:
		region = region.merge(GranPlata.BOUNDS)
	var step := 4.0
	var size := Vector2i(int(region.size.x / step), int(region.size.y / step))
	var image: Image
	var saved := Horneado.leer("mar", "res://scripts/isla_mundo.gd")
	if saved.size() == 1:
		image = Image.create_from_data(size.x, size.y, false, Image.FORMAT_L8, saved[0])
	else:
		# Con las islas grandes es más de un millón de puntos: se reparte por filas entre los núcleos
		var filas := []
		filas.resize(size.y)
		var turno := Mutex.new()
		var tarea := WorkerThreadPool.add_group_task(func(y: int) -> void:
			var fila := PackedByteArray()
			fila.resize(size.x)
			for x in size.x:
				var p := region.position + Vector2(x + 0.5, y + 0.5) * step
				fila[x] = roundi(clampf((Isla.SEA_Y - CityGrid.ground_y(p.x, p.y)) / 10.0, 0.0, 1.0) * 255.0)
			turno.lock()
			filas[y] = fila
			turno.unlock(), size.y, -1, true)
		WorkerThreadPool.wait_for_group_task_completion(tarea)
		var hondo := PackedByteArray()
		for fila: PackedByteArray in filas:
			hondo.append_array(fila)
		image = Image.create_from_data(size.x, size.y, false, Image.FORMAT_L8, hondo)
		Horneado.guardar("mar", [image.get_data()], "res://scripts/isla_mundo.gd")
	var material := ShaderMaterial.new()
	material.shader = SEA_SHADER
	material.set_shader_parameter("shore", ImageTexture.create_from_image(image))
	material.set_shader_parameter("region", Vector4(region.position.x, region.position.y, region.size.x, region.size.y))
	var seco := StreetLayouts.DREN_SECO
	material.set_shader_parameter("seco", Vector4(seco.position.x, seco.position.y, seco.size.x, seco.size.y))
	if Ensanche.enabled:
		material.set_shader_parameter("boca", Vector4(-800.0, 296.0, 60.0, 230.0))
	var plane := PlaneMesh.new()
	plane.size = Vector2(9000, 9000) if not GranPlata.enabled else Vector2(24000, 24000)
	plane.subdivide_width = 8
	plane.subdivide_depth = 8
	var water := MeshInstance3D.new()
	water.name = "Mar"
	water.mesh = plane
	water.material_override = material
	water.position = Vector3(500, Isla.SEA_Y, 0) if not GranPlata.enabled else Vector3(2600, Isla.SEA_Y, 0)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)


# --- Cruces del estrecho ------------------------------------------------------------------

func _bridge(row: float) -> void:
	var concrete := GeoBatch.new()
	var steel := GeoBatch.new()
	var gray := concrete.material(Color(0.78, 0.77, 0.74))
	var curb := concrete.material(Color(0.9, 0.89, 0.86))
	var white := steel.material(Color(0.92, 0.93, 0.95), 0.4, 0.5)
	var dark := steel.material(Color(0.24, 0.27, 0.3), 0.5, 0.5)
	var lamp := steel.material(Color(1.0, 0.86, 0.6), 0.3, 0.0, 1.0)
	var a := Vector2(Isla.BRIDGE_START.x, row)
	var b := Vector2(Isla.BRIDGE_END.x, row)
	var half := Isla.BRIDGE_HALF
	var steps := Isla.BRIDGE_STEPS
	var deck := SurfaceTool.new()
	deck.begin(Mesh.PRIMITIVE_TRIANGLES)
	var road := SurfaceTool.new()
	road.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shell := SurfaceTool.new()
	shell.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paint := SurfaceTool.new()
	paint.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	for i in steps + 1:
		var x := lerpf(a.x, b.x, float(i) / steps)
		var y := Isla.deck_y(x, row) + CityTerrain.COLLISION_LIFT
		var l := Vector3(x, y, a.y - half)
		var r := Vector3(x, y, a.y + half)
		if i > 0:
			# Calzada de asfalto con UV en metros del mundo y rayas pintadas encima
			var corners := [prev_l, l, r, prev_r]
			for index: int in [0, 1, 2, 0, 2, 3]:
				var v: Vector3 = corners[index]
				road.set_normal(Vector3.UP)
				road.set_uv(Vector2(v.x, v.z) / 7.0)
				road.add_vertex(v)
			for stripe: Array in [[-0.17, Color(0.93, 0.74, 0.22)], [0.17, Color(0.93, 0.74, 0.22)], [-6.35, Color(0.92, 0.92, 0.88)], [6.35, Color(0.92, 0.92, 0.88)]]:
				var zc: float = stripe[0]
				var quad := [Vector3(prev_l.x, prev_l.y + 0.03, a.y + zc - 0.07), Vector3(x, y + 0.03, a.y + zc - 0.07), Vector3(x, y + 0.03, a.y + zc + 0.07), Vector3(prev_l.x, prev_l.y + 0.03, a.y + zc + 0.07)]
				for index: int in [0, 1, 2, 0, 2, 3]:
					paint.set_color(stripe[1])
					paint.set_normal(Vector3.UP)
					paint.add_vertex(quad[index])
			# Losa con su canto y su cara inferior. La cara de arriba solo va en la colisión:
			# lo que se ve encima es la calzada pintada
			CityTerrain.quad(deck, prev_l, l, r, prev_r, Vector3.UP)
			for st: SurfaceTool in [deck, shell]:
				CityTerrain.quad(st, prev_l + Vector3.DOWN * 1.6, prev_r + Vector3.DOWN * 1.6, r + Vector3.DOWN * 1.6, l + Vector3.DOWN * 1.6, Vector3.DOWN)
				for side: float in [-1.0, 1.0]:
					var p0 := prev_l if side < 0.0 else prev_r
					var p1 := l if side < 0.0 else r
					CityTerrain.quad(st, p0 + Vector3.DOWN * 1.6, p1 + Vector3.DOWN * 1.6, p1, p0, Vector3(0, 0, side))
			# Parapeto de concreto a cada lado
			var mid := Vector3((x + prev_l.x) * 0.5, (y + prev_l.y) * 0.5, a.y)
			var run := Vector3(x - prev_l.x, y - prev_l.y, 0.0)
			var frame := Basis.looking_at(run.normalized(), Vector3.UP)
			for side: float in [-1.0, 1.0]:
				var at := mid + Vector3(0, 0.55, side * (half - 0.3))
				concrete.box(Vector3(0.45, 1.1, run.length() + 0.02), Transform3D(frame, at), curb, true)
				# Banqueta continua, con rebaje a ras de suelo en las dos orillas.
				var start_h := 0.0 if i == 1 else 0.15
				var end_h := 0.0 if i == steps else 0.15
				var walk := run + Vector3.UP * (end_h - start_h)
				var center := mid + Vector3(0, (start_h + end_h) / 2, side * Isla.WALK_OFFSET)
				var path := Transform3D(Basis.looking_at(walk.normalized(), Vector3.UP), center)
				concrete.box(Vector3(2, 0.16, walk.length() + 0.02), path.translated_local(Vector3.DOWN * 0.08), curb, true)
		prev_l = l
		prev_r = r
	_approach(road, paint, Isla.bridge_city(row), a)
	_approach(road, paint, b, Vector2(Isla.DISTRICT_X[0], row))
	var road_mesh := road.commit()
	var road_instance := MeshInstance3D.new()
	road_instance.mesh = road_mesh
	var asphalt := StandardMaterial3D.new()
	asphalt.albedo_texture = _tex(EDIFICIOS + "T_Concrete_Asphalt_BaseColor.png")
	asphalt.albedo_color = Color(0.78, 0.8, 0.84)
	asphalt.roughness = 0.9
	asphalt.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	road_instance.material_override = asphalt
	var lines := MeshInstance3D.new()
	lines.mesh = paint.commit()
	var lines_material := StandardMaterial3D.new()
	lines_material.vertex_color_use_as_albedo = true
	lines_material.roughness = 0.7
	lines.material_override = lines_material
	lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lines)
	road_instance.position.y = 0.006
	road_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(road_instance)
	var deck_mesh := deck.commit()
	var deck_instance := MeshInstance3D.new()
	deck_instance.mesh = shell.commit()
	deck_instance.material_override = _triplanar(EDIFICIOS + "T_Concrete_BaseColor.png", 4.0)
	add_child(deck_instance)
	var deck_body := StaticBody3D.new()
	add_child(deck_body)
	var deck_shape := CollisionShape3D.new()
	deck_shape.shape = deck_mesh.create_trimesh_shape()
	deck_body.add_child(deck_shape)
	# Pilas bajo la losa hasta el fondo
	var x := a.x + 30.0
	while x < b.x - 10.0:
		var y := Isla.bridge_y(x, row)
		var floor_y := CityGrid.ground_y(x, a.y)
		if y - floor_y > 3.0:
			var height := y - 1.6 - floor_y + 1.0
			concrete.box(Vector3(2.4, height, half * 1.4), Transform3D(Basis.IDENTITY, Vector3(x, floor_y - 1.0 + height * 0.5, a.y)), gray, true)
			concrete.box(Vector3(3.2, 0.9, half * 2.0 + 0.8), Transform3D(Basis.IDENTITY, Vector3(x, y - 2.0, a.y)), gray)
		x += 30.0
	var towers := [lerpf(a.x, b.x, 0.32), lerpf(a.x, b.x, 0.68)]
	if row == Isla.SOUTH_Z:
		towers.clear()
		_south_arches(steel, row, half, lamp)
	for tower_x: float in towers:
		var deck_y := Isla.bridge_y(tower_x, row)
		var floor_y := CityGrid.ground_y(tower_x, a.y)
		var top := Vector3(tower_x, deck_y + 46.0, a.y)
		for side: float in [-1.0, 1.0]:
			# Las patas suben rectas fuera de la losa y se juntan arriba de los coches
			var foot := Vector3(tower_x, floor_y - 1.0, a.y + side * (half + 2.8))
			var knee := Vector3(tower_x, deck_y + 9.0, a.y + side * (half + 2.8))
			_beam(concrete, foot, knee, 2.6, gray, true)
			_beam(concrete, knee, top + Vector3(0, -6.0, side * 1.2), 2.4, gray, true)
		concrete.box(Vector3(3.0, 9.0, 3.6), Transform3D(Basis.IDENTITY, top + Vector3(0, -2.0, 0)), gray)
		concrete.box(Vector3(2.6, 1.6, half * 2.0 + 6.0), Transform3D(Basis.IDENTITY, Vector3(tower_x, deck_y - 2.2, a.y)), gray, true)
		steel.box(Vector3(0.5, 0.5, 0.5), Transform3D(Basis.IDENTITY, top + Vector3(0, 2.8, 0)), lamp)
		# Abanico de tirantes hacia los dos lados del pilón
		for k in range(1, 9):
			for dir: float in [-1.0, 1.0]:
				var along := tower_x + dir * k * 13.0
				var anchor := Vector3(along, Isla.bridge_y(along, row) + 0.6, a.y)
				for side: float in [-1.0, 1.0]:
					var on_deck := anchor + Vector3(0, 0, side * (half - 0.6))
					var on_tower := top + Vector3(dir * 0.8, -2.0 - k * 1.15, side * 0.9)
					_beam(steel, on_deck, on_tower, 0.16, white)
	# Faroles cada 26 m
	var lamp_x := a.x + 12.0
	var flip := 1.0
	while lamp_x < b.x - 8.0:
		var y := Isla.bridge_y(lamp_x, row)
		var post := Vector3(lamp_x, y, a.y + flip * (half - 0.35))
		steel.box(Vector3(0.18, 8.0, 0.18), Transform3D(Basis.IDENTITY, post + Vector3(0, 4.0, 0)), dark)
		steel.box(Vector3(0.14, 0.14, 2.2), Transform3D(Basis.IDENTITY, post + Vector3(0, 8.0, -flip * 1.0)), dark)
		steel.box(Vector3(0.5, 0.18, 0.9), Transform3D(Basis.IDENTITY, post + Vector3(0, 7.9, -flip * 1.9)), lamp)
		lamp_x += 26.0
		flip = -flip
	var stone := concrete.commit(self, 0.0, true)
	stone.material_override = _triplanar(EDIFICIOS + "T_Concrete_BaseColor.png", 3.0)
	steel.commit(self, 610.0, true)
	_crossing_signs(row)
	_bridge_navigation(row)


## Los accesos descansan sobre el terreno. Muestrear también los bordes
## para seguir el desnivel en la transición de la avenida al tablero.
func _approach(road: SurfaceTool, paint: SurfaceTool, start: Vector2, end: Vector2) -> void:
	var steps := ceili(start.distance_to(end) / 2.0)
	for i in steps:
		var a := start.lerp(end, float(i) / steps)
		var b := start.lerp(end, float(i + 1) / steps)
		for stripe: float in [0.0, -0.17, 0.17, -6.35, 6.35]:
			var asphalt := stripe == 0.0
			var width := Isla.BRIDGE_HALF if asphalt else 0.07
			var st := road if asphalt else paint
			var color := Color("f5c047") if absf(stripe) < 1.0 else Color("faf8e8")
			for index: int in [0, 1, 2, 0, 2, 3]:
				var p := a if index == 0 or index == 3 else b
				p.y += stripe + (-width if index < 2 else width)
				var y := CityGrid.ground_y(p.x, p.y) + CityTerrain.COLLISION_LIFT
				st.set_normal(Vector3.UP)
				if asphalt:
					st.set_uv(p / 7.0)
				else:
					st.set_color(color)
					y += 0.03
				st.add_vertex(Vector3(p.x, y, p.y))


## Dos arcos de cobre con péndolas por fuera de las banquetas.
func _south_arches(g: GeoBatch, row: float, half: float, lamp: String) -> void:
	var copper := g.material(Color("ca5935"), 0.42, 0.55)
	var wire := g.material(Color("d7dfd9"), 0.38, 0.6)
	for center: float in [560.0, 710.0]:
		for side: float in [-1.0, 1.0]:
			var previous := Vector3.ZERO
			for i in 21:
				var t := i / 20.0
				var x := center + (t - 0.5) * 150.0
				var foot := Vector3(x, Isla.bridge_y(x, row), row + side * (half + 0.5))
				var peak := foot + Vector3.UP * (34.0 * 4.0 * t * (1.0 - t))
				if i > 0:
					_beam(g, previous, peak, 1.35, copper, true)
				if i > 0 and i < 20:
					_beam(g, foot, peak, 0.16, wire)
					_beam(g, foot, foot - Vector3.BACK * side * 1.15, 0.35, copper)
				if side > 0 and i in [4, 8, 12, 16]:
					_beam(g, peak, peak - Vector3.BACK * (half + 0.5) * 2, 0.76, copper, true)
				if i % 2 == 0:
					g.sphere(0.26, Transform3D(Basis.IDENTITY, peak + Vector3.UP * 0.8), lamp, 6)
				previous = peak


func _crossing_signs(row: float) -> void:
	var g := GeoBatch.new()
	var green := g.material(Color("105348"))
	var frame := g.material(Color("c7d8d2"))
	var letters := g.material(Color("fff2c8"), 0.3, 0.0, 1.0)
	for eastbound: bool in [true, false]:
		var x := Isla.BRIDGE_START.x + 20 if eastbound else Isla.BRIDGE_END.x - 20
		var center := Vector3(x, Isla.bridge_y(x, row), row)
		var gate := Transform3D(Basis(Vector3.UP, -PI / 2 if eastbound else PI / 2), center)
		for side: float in [-1.0, 1.0]:
			g.box(Vector3(0.22, 8.6, 0.22), gate.translated_local(Vector3(side * (Isla.BRIDGE_HALF - 0.28), 4.3, 0)), frame)
		g.box(Vector3(17, 0.26, 0.22), gate.translated_local(Vector3(0, 8.54, 0)), frame)
		g.box(Vector3(13.3, 2.84, 0.3), gate.translated_local(Vector3(0, 7.28, 0)), frame)
		g.box(Vector3(13.04, 2.58, 0.32), gate.translated_local(Vector3(0, 7.28, 0.03)), green)
		var destination := "ISLA PLATA" if eastbound else "PUERTO COBRE"
		g.text(destination, 1.16, 0.03, gate.translated_local(Vector3(0, 7.74, 0.23)), letters)
		g.text(Isla.bridge_name(row), 0.7, 0.03, gate.translated_local(Vector3(0, 6.65, 0.23)), letters)
	g.commit(self, 305.0, false)


## La región de la ciudad termina en x=456 y la de la isla empieza en x=800.
## La franja intermedia sigue la curva de la losa. Los enlaces de las dos
## banquetas entran varios metros en cada región para salvar su margen de horneado.
func _bridge_navigation(row: float) -> void:
	var region := NavigationRegion3D.new()
	var mesh := NavigationMesh.new()
	mesh.cell_size = 0.5
	mesh.cell_height = 0.25
	var vertices := PackedVector3Array()
	var start := CityGrid.border() + 4.0
	var end := ISLAND_NAV_X - 5.0
	var steps := ceili((end - start) / 5.0)
	for i in steps + 1:
		var x := lerpf(start, end, float(i) / steps)
		for side: float in [-1.0, 1.0]:
			vertices.append(Vector3(x, Isla.deck_y(x, row) + CityTerrain.COLLISION_LIFT, row + side * 7.45))
	mesh.set_vertices(vertices)
	for i in steps:
		var k := 2 * i
		mesh.add_polygon(PackedInt32Array([k, k + 2, k + 3, k + 1]))
	NavigationServer3D.map_set_cell_size(get_world_3d().navigation_map, mesh.cell_size)
	region.navigation_mesh = mesh
	add_child(region)
	for side: float in [-1.0, 1.0]:
		var z := row + side * Isla.WALK_OFFSET
		for pair: Vector2 in [Vector2(start - 10, start + 4), Vector2(end - 4, end + 10)]:
			var link := NavigationLink3D.new()
			link.bidirectional = true
			link.start_position = Vector3(pair.x, Isla.deck_y(pair.x, z) + 0.19, z)
			link.end_position = Vector3(pair.y, Isla.deck_y(pair.y, z) + 0.19, z)
			add_child(link)


func _beam(g: GeoBatch, from: Vector3, to: Vector3, width: float, key: String, solid := false) -> void:
	var axis := to - from
	var up := Vector3.UP if absf(axis.normalized().y) < 0.98 else Vector3.BACK
	var frame := Basis.looking_at(axis.normalized(), up)
	g.box(Vector3(width, width, axis.length()), Transform3D(frame, (from + to) * 0.5), key, solid)


# --- Distrito Plata -----------------------------------------------------------------------

func _district() -> void:
	var xs: Array = Isla.DISTRICT_X
	var zs: Array = Isla.DISTRICT_Z
	# Las torres del distrito se ven desde el malecón de Puerto Cobre, al otro lado del estrecho
	var draw := maxf(420.0, Ajustes.num("mapa", "distancia_dibujo") * 2.8)
	var used := 0
	for i in xs.size() - 1:
		for j in zs.size() - 1:
			var x0: float = xs[i] + 7.0 + 3.4
			var x1: float = xs[i + 1] - 7.0 - 3.4
			var z0: float = zs[j] + (7.0 if zs[j] in Isla.AVENUE_ROWS else 5.0) + 3.4
			var z1: float = zs[j + 1] - (7.0 if zs[j + 1] in Isla.AVENUE_ROWS else 5.0) - 3.4
			# La manzana entre los dos puentes, frente a la marina, es la Plaza del Estrecho
			if i == 0 and j == 2:
				_plaza(Rect2(x0, z0, x1 - x0, z1 - z0))
				continue
			# Solo la calle entre la Bolsa y la plaza conserva la hilera de oficinas históricas.
			if j != 1:
				continue
			for row: int in 2:
				var facing := PI if row == 0 else 0.0
				var cursor := x0
				var room := (z1 - z0) * 0.5 - 0.4
				while cursor < x1 - 9.0:
					used += 1
					_rng.seed = 31000 + used * 53 + i * 7 + j * 11 + row
					var front := z0 if row == 0 else z1
					var roll := _rng.randf()
					# Una de cada cuatro es oficina de piezas (ladrillo, cantera o vidrio); las demás son
					# torres de fachada fotográfica con basamento de cantera, cada una con su alto y su fachada
					if roll < 0.28:
						var variant := used % 24
						var mesh := _office(variant)
						var box := mesh.get_aabb()
						if cursor + box.size.x > x1 + 0.5 or box.size.z > room + 2.0:
							cursor += 4.0
							continue
						var p := Vector2(cursor + box.size.x * 0.5, front + box.size.z * 0.5 if row == 0 else front - box.size.z * 0.5)
						_building("oficina%d" % variant, mesh, p, facing, draw)
						cursor += box.size.x + 0.8
						continue
					var w := minf(_rng.randf_range(12.0, 22.0), x1 - cursor)
					if w < 10.0:
						break
					var d := minf(_rng.randf_range(12.0, 17.0), room)
					# Más altas hacia el puente y el malecón, más bajas hacia el cerro
					var tall := 1.0 - clampf((cursor - 850.0) / 160.0, 0.0, 1.0) * 0.6
					var floors := int(_rng.randf_range(6.0, 24.0) * tall) + 4
					var facade: String = IslaTaller.FACHADAS.keys()[_rng.randi() % IslaTaller.FACHADAS.size()]
					var p := Vector2(cursor + w * 0.5, front + d * 0.5 if row == 0 else front - d * 0.5)
					var seed_value := 9000 + used
					_lot("torre", p, facing, w, d, 0.2, func(suelo: Callable) -> ArrayMesh:
						return IslaTaller.torre(seed_value, w, d, floors, facade, suelo), draw)
					cursor += w + _rng.randf_range(0.0, 1.5)


## Colores de muro por acabado. El aplanado va en tonos pastel, como los barrios de casas pintadas
const PASTELS := [Color(0.97, 0.92, 0.8), Color(0.78, 0.86, 0.74), Color(0.74, 0.84, 0.94), Color(0.96, 0.8, 0.78),
	Color(0.96, 0.85, 0.58), Color(0.98, 0.97, 0.94), Color(0.84, 0.78, 0.9), Color(0.7, 0.82, 0.8)]
const PAINTS := [Color(0.92, 0.92, 0.9), Color(0.48, 0.52, 0.56), Color(0.3, 0.42, 0.36), Color(0.28, 0.32, 0.44), Color(0.62, 0.3, 0.28)]
const BRICKS := [Color(1, 1, 1), Color(0.72, 0.5, 0.42), Color(0.95, 0.82, 0.62), Color(0.7, 0.68, 0.7), Color(0.58, 0.4, 0.36)]
const TRIMS := [Color(1, 1, 1), Color(0.86, 0.9, 0.95), Color(1.0, 0.92, 0.8), Color(0.75, 0.78, 0.8), Color(0.3, 0.3, 0.32)]
const ACCENTS := [Color(0.2, 0.42, 0.3), Color(0.18, 0.24, 0.42), Color(0.5, 0.16, 0.18), Color(0.12, 0.12, 0.14), Color(0.16, 0.45, 0.48), Color(0.7, 0.52, 0.16)]


## Color del muro según el acabado
func _wall_color(finish: String, n: int) -> Color:
	match finish:
		"aplanado":
			return PASTELS[n % PASTELS.size()]
		"ladrillo_pintado":
			return PAINTS[n % PAINTS.size()]
		"cantera":
			return [Color(1.0, 0.96, 0.88), Color(0.86, 0.84, 0.8), Color(0.95, 0.86, 0.76)][n % 3]
	return BRICKS[n % BRICKS.size()]


func _office(variant: int) -> ArrayMesh:
	var key := "oficina%d" % variant
	if _meshes.has(key):
		return _meshes[key]
	# Una de cada cuatro es de vidrio; las demás cambian de acabado, de alto, de ancho y de fondo
	var style := "vidrio" if variant % 4 == 1 else "oficina"
	var finish: String = ["ladrillo", "cantera", "aplanado", "ladrillo_pintado"][(variant / 2) % 4]
	if style == "vidrio":
		finish = "ladrillo_pintado"
	var wall := _wall_color(finish, variant * 3 + 1)
	if style == "vidrio":
		wall = [Color(0.86, 0.88, 0.9), Color(0.35, 0.38, 0.42), Color(0.66, 0.7, 0.72), Color(0.42, 0.5, 0.46)][variant % 4]
	var w := 5 + variant % 5
	var d := 5 + (variant / 5) % 3
	var floors := 3 + (variant * 7) % 6
	var mesh := IslaFachadas.with_lods(IslaFachadas.build(style, w, d, floors, 700 + variant, wall, TRIMS[(variant + 1) % TRIMS.size()], ACCENTS[(variant + 2) % ACCENTS.size()], finish))
	_meshes[key] = mesh
	return mesh


func _plaza(rect: Rect2) -> void:
	var g := GeoBatch.new()
	var stone := g.material(Color(0.86, 0.84, 0.8))
	var bronze := g.material(Color(0.42, 0.36, 0.26), 0.4, 0.6)
	var c := rect.get_center()
	var base := _on_ground(c)
	# Obelisco de la Plaza del Estrecho con su fuente
	g.cyl(7.5, 7.8, 0.7, Transform3D(Basis.IDENTITY, base + Vector3(0, 0.35, 0)), stone, 32, true)
	g.cyl(6.6, 6.6, 0.3, Transform3D(Basis.IDENTITY, base + Vector3(0, 0.62, 0)), g.material(Color(0.25, 0.55, 0.6), 0.2), 32)
	g.box(Vector3(2.6, 2.4, 2.6), Transform3D(Basis.IDENTITY, base + Vector3(0, 1.6, 0)), stone, true)
	g.prism(Vector3(1.6, 16.0, 1.6), Transform3D(Basis.IDENTITY, base + Vector3(0, 10.8, 0)), stone)
	g.box(Vector3(1.6, 14.0, 1.6), Transform3D(Basis.IDENTITY, base + Vector3(0, 9.8, 0)), stone, true)
	g.box(Vector3(0.9, 0.9, 0.9), Transform3D(Basis(Vector3.UP, PI * 0.25), base + Vector3(0, 17.3, 0)), bronze)
	g.text("ISLA PLATA", 0.7, 0.05, Transform3D(Basis.IDENTITY, base + Vector3(0, 2.2, 1.33)), bronze)
	g.commit(self, 300.0)
	_take(c, 9.0)


# --- Los Almacenes ------------------------------------------------------------------------

func _warehouse(variant: int) -> ArrayMesh:
	var key := "bodega%d" % variant
	if _meshes.has(key):
		return _meshes[key]
	var finish := "ladrillo_pintado" if variant % 3 == 2 else "ladrillo"
	if variant >= 6:
		finish = "cantera" if variant % 2 == 0 else "aplanado"
	var bricks := [Color(0.62, 0.45, 0.4), Color(0.8, 0.62, 0.5), Color(0.5, 0.42, 0.42), Color(0.9, 0.78, 0.62)]
	var wall: Color = bricks[variant % 4] if finish == "ladrillo" else PAINTS[(variant + 1) % PAINTS.size()]
	var accents := [Color(0.22, 0.3, 0.26), Color(0.35, 0.18, 0.14), Color(0.14, 0.16, 0.2), Color(0.4, 0.36, 0.3)]
	var mesh := IslaFachadas.build("bodega", 8 + variant % 5, 6 + variant % 3, 2 + variant % 3, 500 + variant, (wall if finish.begins_with("ladrillo") else _wall_color(finish, variant)), Color(0.85, 0.82, 0.78), accents[(variant + 1) % 4], finish)
	_meshes[key] = mesh
	return mesh


func _docks() -> void:
	var draw := maxf(300.0, Ajustes.num("mapa", "distancia_dibujo") * 1.8)
	# Naves de lámina y bodegas de ladrillo a los dos lados de la calle de los muelles
	var k := 0
	for side: float in [-1.0, 1.0]:
		var x := 892.0
		var stop := 1236.0 if side < 0.0 else 1230.0
		while x < stop:
			k += 1
			_rng.seed = 5200 + k * 13
			var road_z := -238.0
			if _rng.randf() < 0.35:
				var variant := k % 10
				var mesh := _warehouse(variant)
				var box := mesh.get_aabb()
				var p := Vector2(x + box.size.x * 0.5, road_z + side * (10.0 + box.size.z * 0.5))
				x += box.size.x + 6.0
				if StreetPlan.street_distance(p) < 9.5 + box.size.z * 0.5 - 2.0 or not _free(p, box.size.z * 0.5):
					continue
				_building("bodega%d" % variant, mesh, p, 0.0 if side < 0.0 else PI, draw)
				continue
			var w := _rng.randf_range(16.0, 30.0)
			var d := _rng.randf_range(14.0, 22.0)
			var p := Vector2(x + w * 0.5, road_z + side * (10.0 + d * 0.5))
			x += w + _rng.randf_range(4.0, 9.0)
			if StreetPlan.street_distance(p) < 9.5 + d * 0.5 - 2.0 or not _free(p, minf(w, d) * 0.5):
				continue
			var seed_value := 6100 + k
			_lot("bodega", p, 0.0 if side < 0.0 else PI, w, d, 0.15, func(suelo: Callable) -> ArrayMesh:
				return IslaTaller.nave(seed_value, w, d, suelo), draw)
	# Oficinas de las navieras frente a la última calle del distrito, de espaldas a las bodegas
	var office_x := 862.0
	var n := 0
	while office_x < 1086.0:
		var variant := (n * 5 + 3) % 12
		var mesh := _office(variant)
		var box := mesh.get_aabb()
		var p := Vector2(office_x + box.size.x * 0.5, -150.0 - 10.4 - box.size.z * 0.5)
		office_x += box.size.x + 1.2
		n += 1
		if StreetPlan.street_distance(p) < 8.0 + box.size.z * 0.5 - 2.0 or not _free(p, box.size.z * 0.5):
			continue
		_building("oficina%d" % variant, mesh, p, 0.0, draw)
	# Explanada del muelle: bitas a la orilla, faroles y carga suelta junto a las bodegas
	var quay := GeoBatch.new()
	var iron := quay.material(Color(0.16, 0.17, 0.18), 0.5, 0.6)
	var lamp := _mesh("res://assets/isla/calle/Streetlight_Single.glb")
	# Dos grúas de pórtico sobre rieles en el muelle de carga, visibles desde la ciudad
	var steel := GeoBatch.new()
	for crane_x: float in [1020.0, 1110.0]:
		_crane(steel, Vector2(crane_x, Isla.DOCK_Z + 11.0))
	var qx := 870.0
	while qx < 1250.0:
		var edge := Vector2(qx, Isla.DOCK_Z + 2.2)
		if Isla.shore(edge) > 0.5 and _free(edge, 1.0):
			var base := _on_ground(edge)
			quay.cyl(0.28, 0.34, 0.7, Transform3D(Basis.IDENTITY, base + Vector3(0, 0.35, 0)), iron, 8, true)
			quay.cyl(0.42, 0.42, 0.1, Transform3D(Basis.IDENTITY, base + Vector3(0, 0.72, 0)), iron, 8)
			if lamp != null and int(qx) % 36 == 6:
				_place("farol_muelle", lamp, Transform3D(Basis(Vector3.UP, PI), _on_ground(edge + Vector2(0, 5.0))), 200.0)
		qx += 12.0
	# Contenedores de lámina en pilas de uno a tres, de colores de naviera, esperando barco
	var boxes := IslaTaller.new()
	var liveries := [Color("b8322c"), Color("2f5d9c"), Color("e0a526"), Color("3f7f4a"), Color("dc6b2a"), Color("8a9298"), Color("1f3b5a"), Color("6b4a8a")]
	for pile in 60:
		var p := Vector2(_rng.randf_range(880, 1240), _rng.randf_range(Isla.DOCK_Z + 8.0, -262.0))
		if StreetPlan.street_distance(p) < 12.0 or not _free(p, 7.0):
			continue
		var yaw: float = [0.0, PI * 0.5][_rng.randi() % 2] + _rng.randf_range(-0.04, 0.04)
		var basis := Basis(Vector3.UP, yaw)
		var long := _rng.randf() < 0.5
		var size := Vector3(2.44, 2.6, 12.2 if long else 6.1)
		var lowest := INF
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2.ZERO]:
			var q := basis * Vector3(c.x * size.x * 0.5, 0, c.y * size.z * 0.5)
			lowest = minf(lowest, CityGrid.ground_y(p.x + q.x, p.y + q.z))
		var highest := CityGrid.ground_y(p.x, p.y)
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var q := basis * Vector3(c.x * size.x * 0.5, 0, c.y * size.z * 0.5)
			highest = maxf(highest, CityGrid.ground_y(p.x + q.x, p.y + q.z))
		# Solo en el patio parejo: en pendiente quedarían colgados
		if highest - lowest > 0.35:
			continue
		var levels := _rng.randi_range(1, 3)
		for level in levels:
			var center := Vector3(p.x, highest + size.y * (level + 0.5), p.y)
			var shift := basis * Vector3(_rng.randf_range(-0.1, 0.1), 0, _rng.randf_range(-0.2, 0.2))
			var color: Color = liveries[_rng.randi() % liveries.size()]
			boxes.box("lamina_clara", center + shift, size, color, basis)
			# Puertas con sus barras de cierre al fondo
			var door := center + shift + basis * Vector3(0, 0, size.z * 0.5 + 0.02)
			for bar in 4:
				boxes.box("metal", door + basis * Vector3(-0.9 + bar * 0.6, 0, 0.03), Vector3(0.05, size.y - 0.3, 0.05), Color("2a2d30"), basis)
			_solid(size, Transform3D(basis, center + shift))
		# El escalón entre el patio y la base del contenedor se rellena con una losa
		boxes.box("concreto", Vector3(p.x, (highest + lowest) * 0.5 - 0.1, p.y), Vector3(size.x + 0.4, highest - lowest + 0.2, size.z + 0.4), Color(0.6, 0.6, 0.58), basis)
		_take(p, 6.5)
		registry.append({"tipo": "objeto", "nombre": "contenedor", "p": p, "r": maxf(size.x, size.z) * 0.5})
	preload("res://scripts/carga_puerto.gd").muelle(self,quay)
	var containers := MeshInstance3D.new()
	containers.mesh = boxes.commit()
	containers.visibility_range_end = 320.0
	add_child(containers)
	quay.commit(self, 200.0)
	steel.commit(self, 900.0)
	# Muelles de madera sobre pilotes hacia el norte
	var wood := GeoBatch.new()
	var plank := wood.material(Color(0.62, 0.48, 0.34))
	var post := wood.material(Color(0.35, 0.27, 0.2))
	for pier_x: float in [905.0, 985.0, 1065.0, 1145.0]:
		var start := Vector3(pier_x, Isla.DOCK_LEVEL - 0.1, Isla.DOCK_Z + 2.0)
		var length := 46.0
		wood.box(Vector3(7.0, 0.4, length), Transform3D(Basis.IDENTITY, start + Vector3(0, 0, -length * 0.5)), plank, true)
		for s: float in [-1.0, 1.0]:
			for t in range(0, int(length), 6):
				var pile := start + Vector3(s * 3.2, -3.5, -t - 2.0)
				wood.cyl(0.22, 0.25, 8.0, Transform3D(Basis.IDENTITY, pile), post, 6, true)
		# Bitas y cajas en la punta
		for t in 3:
			wood.box(Vector3(1.2, 1.0, 1.2), Transform3D(Basis(Vector3.UP, t * 0.4), start + Vector3(-1.6 + t * 1.4, 0.7, -length + 4.0)), plank, true)
	var docks := wood.commit(self, 260.0)
	docks.material_override = _triplanar(EDIFICIOS + "T_MetalConcrete_BaseColor.png", 2.5)


## Grúa de pórtico armada con vigas: patas con riostras, pluma de celosía sobre el agua, cabina y tirantes
func _crane(g: GeoBatch, foot: Vector2) -> void:
	var red := g.material(Color(0.72, 0.2, 0.12), 0.6, 0.3)
	var white := g.material(Color(0.88, 0.88, 0.86), 0.6, 0.2)
	var dark := g.material(Color(0.12, 0.12, 0.13), 0.5, 0.6)
	var glass := g.material(Color(0.25, 0.35, 0.42), 0.2, 0.4)
	var y := CityGrid.ground_y(foot.x, foot.y)
	var o := Vector3(foot.x, y, foot.y)
	var hx := 8.0
	var front := -8.5
	var back := 8.5
	var deck := 26.0
	# Rieles a lo largo del muelle
	for rz: float in [front, back]:
		g.box(Vector3(60.0, 0.12, 0.5), Transform3D(Basis.IDENTITY, o + Vector3(0, 0.06, rz)), dark)
	# Patas y bogies
	for sx: float in [-hx, hx]:
		for sz: float in [front, back]:
			_beam(g, o + Vector3(sx, 1.2, sz), o + Vector3(sx, deck, sz), 1.1, red, true)
			g.box(Vector3(3.2, 1.2, 1.6), Transform3D(Basis.IDENTITY, o + Vector3(sx, 0.6, sz)), dark, true)
		# Travesaño bajo y cruz de San Andrés de cada costado
		_beam(g, o + Vector3(sx, 9.0, front), o + Vector3(sx, 9.0, back), 0.8, red)
		_beam(g, o + Vector3(sx, 9.0, front), o + Vector3(sx, deck - 1.0, back), 0.45, red)
		_beam(g, o + Vector3(sx, 9.0, back), o + Vector3(sx, deck - 1.0, front), 0.45, red)
	for sz: float in [front, back]:
		_beam(g, o + Vector3(-hx, deck, sz), o + Vector3(hx, deck, sz), 1.2, red)
	# Pluma: dos cordones de celosía que salen 42 m sobre el agua y 16 m hacia tierra
	var tip := -50.0
	var tail := 24.0
	for sx: float in [-2.2, 2.2]:
		_beam(g, o + Vector3(sx, deck + 1.0, tip), o + Vector3(sx, deck + 1.0, tail), 0.9, white)
		_beam(g, o + Vector3(sx, deck + 4.2, tip + 4.0), o + Vector3(sx, deck + 4.2, tail), 0.5, white)
		var t := tip + 4.0
		var up := true
		while t < tail - 4.0:
			var a := o + Vector3(sx, deck + (1.0 if up else 4.2), t)
			var b := o + Vector3(sx, deck + (4.2 if up else 1.0), t + 4.0)
			_beam(g, a, b, 0.22, white)
			t += 4.0
			up = not up
	var cross := tip
	while cross <= tail:
		_beam(g, o + Vector3(-2.2, deck + 1.0, cross), o + Vector3(2.2, deck + 1.0, cross), 0.3, white)
		cross += 8.0
	# Contrapeso, sala de máquinas y cabina colgada bajo la pluma
	g.box(Vector3(6.0, 3.2, 7.0), Transform3D(Basis.IDENTITY, o + Vector3(0, deck + 3.0, tail - 4.0)), white)
	g.box(Vector3(5.0, 2.4, 5.0), Transform3D(Basis.IDENTITY, o + Vector3(0, deck - 1.0, tail - 5.0)), dark)
	g.box(Vector3(2.6, 2.4, 3.0), Transform3D(Basis.IDENTITY, o + Vector3(0, deck - 1.4, front - 3.0)), glass)
	g.box(Vector3(2.8, 0.4, 3.2), Transform3D(Basis.IDENTITY, o + Vector3(0, deck - 0.1, front - 3.0)), white)
	# Torre en A sobre las patas y tirantes a la punta y a la cola
	var apex := o + Vector3(0, deck + 20.0, 0.0)
	for sx: float in [-hx + 1.0, hx - 1.0]:
		_beam(g, o + Vector3(sx, deck, front), apex + Vector3(sx * 0.3, 0, 0), 0.7, red)
		_beam(g, o + Vector3(sx, deck, back), apex + Vector3(sx * 0.3, 0, 0), 0.7, red)
	for sx: float in [-2.2, 2.2]:
		_beam(g, apex + Vector3(sx * 0.5, 0, 0), o + Vector3(sx, deck + 4.2, tip + 4.0), 0.12, dark)
		_beam(g, apex + Vector3(sx * 0.5, 0, 0), o + Vector3(sx, deck + 4.2, tip + 22.0), 0.12, dark)
		_beam(g, apex + Vector3(sx * 0.5, 0, 0), o + Vector3(sx, deck + 4.2, tail - 2.0), 0.12, dark)
	# El carro recorre la pluma. Los cables se acortan antes de cruzar el muelle.
	var rig := Node3D.new()
	add_child(rig)
	rig.position = o + Vector3(0, deck, tip + 14)
	var cables := GeoBatch.new()
	for sx: float in [-1.2, 1.2]:
		cables.box(Vector3(0.08, 1, 0.08), Transform3D(Basis.IDENTITY, Vector3(sx, -0.5, 0)), dark)
	var lines := cables.commit(rig, 440)
	var cargo := GeoBatch.new()
	cargo.box(Vector3(5.0, 0.6, 2.4), Transform3D.IDENTITY, red)
	cargo.box(Vector3(6.1, 2.6, 2.44), Transform3D(Basis.IDENTITY, Vector3(0, -1.6, 0)), cargo.material(Color("bc7229") if foot.x < 1050 else Color("297784")))
	for i in 15:
		cargo.box(Vector3(0.1, 2.5, 2.52), Transform3D(Basis.IDENTITY, Vector3(-2.8 + 0.4 * i, -1.6, 0)), dark)
	var load_mesh := cargo.commit(rig, 440)
	var hoist := func(length: float) -> void:
		lines.scale.y = length
		load_mesh.position.y = -length
	hoist.call(14.0)
	var cycle := rig.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	cycle.tween_interval(1.0 if foot.x < 1050 else 4.0)
	for z: float in [12.0, tip + 14.0]:
		cycle.tween_method(hoist, 14.0, 6.0, 3.5)
		cycle.tween_property(rig, "position:z", o.z + z, 8.5)
		cycle.tween_method(hoist, 6.0, 14.0, 3.5)
	_take(foot, 12.0)


# --- Parques y hoteles de la playa ----------------------------------------------------------

func _parks() -> void:
	var draw := maxf(300.0, Ajustes.num("mapa", "distancia_dibujo") * 1.8)
	# Hoteles chicos frente a la última calle del distrito, mirando hacia la ciudad, con la playa atrás
	var x := 858.0
	var n := 0
	while x < 1004.0:
		n += 1
		_rng.seed = 8300 + n * 17
		var w := _rng.randf_range(12.0, 20.0)
		var d := _rng.randf_range(11.0, 15.0)
		var floors := _rng.randi_range(3, 6)
		var p := Vector2(x + w * 0.5, 100.0 + 10.4 + d * 0.5)
		x += w + _rng.randf_range(1.5, 4.0)
		if StreetPlan.street_distance(p) < 8.0 + d * 0.5 - 2.0 or not _free(p, minf(w, d) * 0.5):
			continue
		var seed_value := 8800 + n
		_lot("hotel", p, PI, w, d, 0.3, func(suelo: Callable) -> ArrayMesh:
			return IslaTaller.hotel(seed_value, w, d, floors, suelo), draw)
	# Árboles en grupos, no en retícula: cerezos y abedules cerca de la calle, fresnos adentro
	var bench := IslaTaller.banca()
	var planted := 0
	for k in 900:
		var p := Vector2(_rng.randf_range(820, 1050), _rng.randf_range(-146, 170))
		if not Isla.park(p):
			continue
		var d := StreetPlan.street_distance(p)
		if d < 10.5 or not _free(p, 3.2):
			continue
		# Arboledas con claros en medio, no un huerto parejo
		if sin(p.x * 0.07) * cos(p.y * 0.09) + _rng.randf_range(-0.25, 0.25) < -0.15:
			continue
		var model: String
		var size := _rng.randf_range(1.25, 1.65)
		if d < 16.0:
			model = STREET_TREES[_rng.randi() % STREET_TREES.size()]
			size = 1.0
		elif _rng.randf() < 0.2:
			model = BUSHES[_rng.randi() % BUSHES.size()]
			size = 1.2
		else:
			model = ["CommonTree_1", "CommonTree_2", "CommonTree_3", "CommonTree_4", "CommonTree_5", "TwistedTree_1", "TwistedTree_3", "Pine_2", "Birch_3"][_rng.randi() % 9]
		_tree(model, p, size, 160.0)
		_take(p, 3.0)
		planted += 1
		# Bancas a la sombra, de cara a la calle
		if bench != null and planted % 4 == 0:
			var spot := p + Vector2(4.6, 0.0).rotated(_rng.randf() * TAU)
			if _free(spot, 1.0) and StreetPlan.street_distance(spot) > 10.0:
				_place("banca_isla", bench, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), _on_ground(spot)), 90.0, false)
				_take(spot, 1.0)


## Malecón del estrecho: barandal sobre el muro, hilera de árboles y bancas que miran a Puerto Cobre
func _malecon() -> void:
	var g := GeoBatch.new()
	var iron := g.material(Color(0.2, 0.24, 0.26), 0.45, 0.6)
	var bench := IslaTaller.banca()
	var rail_x := Isla.SEAWALL_X + 1.4
	var z := -160.0
	while z < 160.0:
		var p := Vector2(rail_x, z)
		# El estribo del puente corta el barandal
		if absf(z - 24) > 4.0 and Isla.bridge_clearance(z) > 4.0 and Isla.shore(p) > 0.4:
			var base := _on_ground(p)
			g.cyl(0.05, 0.05, 1.05, Transform3D(Basis.IDENTITY, base + Vector3(0, 0.52, 0)), iron, 6)
			g.box(Vector3(0.08, 0.08, 2.0), Transform3D(Basis.IDENTITY, base + Vector3(0, 1.05, 1.0)), iron)
			g.box(Vector3(0.04, 0.04, 2.0), Transform3D(Basis.IDENTITY, base + Vector3(0, 0.55, 1.0)), iron)
		z += 2.0
	g.commit(self, 160.0)
	var k := 0
	z = -146.0
	while z < 146.0:
		var tree := Vector2(Isla.SEAWALL_X + 13.0, z)
		if Isla.bridge_clearance(z) > 8.0 and StreetPlan.street_distance(tree) > 7.5 and _free(tree, 2.0):
			_tree(STREET_TREES[k % STREET_TREES.size()], tree, 0.95, 180.0)
			k += 1
			var seat := Vector2(Isla.SEAWALL_X + 5.0, z + 6.0)
			if bench != null and Isla.bridge_clearance(seat.y) > 6.0 and _free(seat, 1.0):
				# La banca da la espalda al distrito y mira al estrecho
				_place("banca_malecon", bench, Transform3D(Basis(Vector3.UP, -PI * 0.5), _on_ground(seat)), 100.0, false)
				_take(seat, 1.0)
		z += 13.0


# --- Las Terrazas -------------------------------------------------------------------------

func _terraces() -> void:
	var draw := maxf(300.0, Ajustes.num("mapa", "distancia_dibujo") * 1.8)
	var index := 0
	# Escalinatas de piedra entre terrazas. Siguen el terreno peldaño por peldaño, cada bloque
	# baja hasta el suelo y se cortan antes de pisar una calle o su banqueta
	var g := GeoBatch.new()
	var stone := g.material(Color(0.8, 0.78, 0.74))
	var cheek := g.material(Color(0.66, 0.64, 0.6))
	var iron := g.material(Color(0.12, 0.13, 0.14), 0.45, 0.6)
	for flight: Array in Isla.stairs:
		var from: Vector2 = flight[0]
		var to: Vector2 = flight[1]
		var width: float = flight[2]
		var run := from.distance_to(to)
		var steps := maxi(4, int(run / 0.42))
		var dir := (to - from) / run
		var yaw := atan2(dir.x, dir.y)
		var flat := Basis(Vector3.UP, yaw)
		var side := Vector2(dir.y, -dir.x)
		var rail_points: Array[Vector3] = []
		# Primero se marcan los peldaños libres; los tramos de menos de ocho peldaños entre dos
		# calles no se arman, porque quedarían como un bloque suelto en la ladera
		var usable: Array[bool] = []
		for k in steps:
			usable.append(StreetPlan.street_distance(from.lerp(to, (k + 0.5) / steps)) >= 7.4)
		var k0 := 0
		while k0 < steps:
			if not usable[k0]:
				k0 += 1
				continue
			var k1 := k0
			while k1 < steps and usable[k1]:
				k1 += 1
			if k1 - k0 < 8:
				for k in range(k0, k1):
					usable[k] = false
			k0 = k1
		for k in steps:
			var p := from.lerp(to, (k + 0.5) / steps)
			if not usable[k]:
				rail_points.append(Vector3.INF)
				continue
			var top := CityGrid.ground_y(p.x, p.y) + 0.14
			var bottom := top
			for corner: Vector2 in [p + side * width * 0.5, p - side * width * 0.5, p + dir * run / steps * 0.5, p - dir * run / steps * 0.5]:
				bottom = minf(bottom, CityGrid.ground_y(corner.x, corner.y))
			bottom -= 0.4
			g.box(Vector3(width, top - bottom, run / steps + 0.03), Transform3D(flat, Vector3(p.x, (top + bottom) * 0.5, p.y)), stone, true)
			for s2: float in [-1.0, 1.0]:
				var q := p + side * s2 * (width * 0.5 + 0.2)
				var low := minf(CityGrid.ground_y(q.x, q.y), bottom)
				g.box(Vector3(0.4, top + 0.45 - low, run / steps + 0.03), Transform3D(flat, Vector3(q.x, (top + 0.45 + low) * 0.5, q.y)), cheek)
			rail_points.append(Vector3(p.x, top, p.y))
		# Pasamanos de hierro en los dos muros
		for s2: float in [-1.0, 1.0]:
			var offset := Vector3(side.x, 0, side.y) * s2 * (width * 0.5 + 0.2)
			for k in range(0, rail_points.size() - 3, 3):
				var a: Vector3 = rail_points[k]
				var b: Vector3 = rail_points[k + 3]
				if a == Vector3.INF or b == Vector3.INF:
					continue
				a += offset + Vector3.UP * 1.45
				b += offset + Vector3.UP * 1.45
				g.box(Vector3(0.06, 1.0, 0.06), Transform3D(Basis.IDENTITY, a - Vector3.UP * 0.5), iron)
				g.box(Vector3(0.05, 0.05, a.distance_to(b)), Transform3D(Basis.looking_at(b - a, Vector3.UP), (a + b) * 0.5), iron)
		# La escalinata aparta su franja, no un círculo de todo su largo
		for k in int(run / 3.0) + 1:
			_take(from.lerp(to, k * 3.0 / run), width * 0.5 + 2.0)
		registry.append({"tipo": "escalinata", "nombre": "escalinata", "puntos": rail_points, "ancho": width})
	var stairs := g.commit(self, 220.0)
	stairs.material_override = _triplanar(IslaTaller.SUP + "sillares_diff.jpg", 3.0)
	# Las casas solo se cuidan de lo que ya estaba antes que ellas; entre vecinas van pegadas.
	# Cada casa es distinta: ancho, pisos, techo, color, porche o escalinata salen de su semilla
	var before := _taken.size()
	for ring_index in Isla.rings.size():
		var ring: PackedVector2Array = Isla.rings[ring_index]
		# Largo acumulado de la terraza para caminarla de corrido, sin cortes en cada vértice
		var marks := PackedFloat32Array([0.0])
		for i in range(1, ring.size()):
			marks.append(marks[i - 1] + ring[i - 1].distance_to(ring[i]))
		var total := marks[marks.size() - 1]
		for side: float in [-1.0, 1.0]:
			var t := 4.0
			var block := 0
			while t < total - 4.0:
				index += 1
				var seed_value := 7000 + index * 37 + ring_index * 1009 + (1 if side > 0.0 else 0)
				_rng.seed = seed_value
				var villa := ring_index == 2 or (ring_index == 1 and block % 4 == 0)
				var span := _rng.randf_range(19.0, 23.0) if villa else _rng.randf_range(5.0, 8.6)
				var depth := _rng.randf_range(9.0, 11.5)
				var mid := t + span * 0.5
				var seg := 0
				while seg < marks.size() - 2 and marks[seg + 1] < mid:
					seg += 1
				var a := ring[seg]
				var b := ring[seg + 1]
				var dir := (b - a).normalized()
				var normal := Vector2(-dir.y, dir.x)
				var setback := 10.0 + depth * 0.5
				var p := a + dir * (mid - marks[seg]) + normal * side * setback
				# Casas pegadas en hileras de cinco a siete, con un callejón entre hileras
				block += 1
				# En el lado de adentro de la curva las casas se juntan, así que se avanza un poco más
				var squeeze := maxf(1.0, a.distance_to(Isla.PEAK) / maxf(p.distance_to(Isla.PEAK), 1.0))
				var gap := 0.12 if block % (5 + index % 3) != 0 else 4.5
				t += (span + (3.6 if villa else gap)) * squeeze
				if not _free_until(p, span * 0.53 if villa else minf(span, depth) * 0.48, before):
					continue
				if StreetPlan.street_distance(p) < setback - 1.5:
					continue
				var facing := atan2(-normal.x * side, -normal.y * side)
				if villa:
					var tangent := dir * (span * 0.5)
					if mid + span * 0.5 > total or minf(StreetPlan.street_distance(p + tangent), StreetPlan.street_distance(p - tangent)) < 13.0:
						continue
					_costa.villa(p, facing, span, index)
					_take(p, span * 0.55)
					continue
				# Del lado de arriba la planta baja sube con escalinata hasta media ladera
				var back := p - normal * side * depth * 0.5
				var front := p + normal * side * (depth * 0.5 + 1.2)
				var climb := CityGrid.ground_y(back.x, back.y) - CityGrid.ground_y(front.x, front.y)
				var lift := 0.36 + clampf(climb * 0.4, 0.0, 1.6)
				_lot("casa", p, facing, span, depth, lift, func(suelo: Callable) -> ArrayMesh:
					return IslaTaller.casa(seed_value, span, depth, suelo), draw)
		_rng.seed = 4100 + ring_index
		# Cerezos y abedules de banqueta entre las casas
		for i in range(0, ring.size() - 1, 2):
			var a := ring[i]
			var b := ring[i + 1]
			var dir := (b - a).normalized()
			var tree_p := (a + b) * 0.5 + Vector2(-dir.y, dir.x) * 8.4 * (1.0 if i % 4 == 0 else -1.0)
			if _free(tree_p, 2.0):
				_tree(STREET_TREES[(i + ring_index) % STREET_TREES.size()], tree_p, 0.8)


# --- Cumbre y faro ------------------------------------------------------------------------

func _summit() -> void:
	var g := GeoBatch.new()
	var dark := g.material(Color(0.2, 0.22, 0.25))
	var base := _on_ground(Isla.SUMMIT)
	# Observatorio armado con cantera y cúpula de cobre; el pórtico mira al poniente, hacia
	# Puerto Cobre, y la torre de la cúpula queda al centro de la explanada
	_lot("observatorio", Isla.SUMMIT + Vector2(-8.0, 0.0), -PI * 0.5, 26.0, 12.0, 0.4, func(suelo: Callable) -> ArrayMesh:
		return IslaTaller.observatorio(suelo), 900.0)
	# Antena de radio a un lado
	var mast := base + Vector3(13, 0, 17)
	for s in 6:
		var y := s * 6.0
		g.box(Vector3(0.25, 6.0, 0.25), Transform3D(Basis.IDENTITY, mast + Vector3(-1.1, y + 3.0, -1.1)), dark, s == 0)
		g.box(Vector3(0.25, 6.0, 0.25), Transform3D(Basis.IDENTITY, mast + Vector3(1.1, y + 3.0, -1.1)), dark)
		g.box(Vector3(0.25, 6.0, 0.25), Transform3D(Basis.IDENTITY, mast + Vector3(0.0, y + 3.0, 1.1)), dark)
		g.box(Vector3(2.6, 0.15, 0.15), Transform3D(Basis.IDENTITY, mast + Vector3(0, y + 6.0, -1.1)), dark)
	g.box(Vector3(0.4, 0.4, 0.4), Transform3D(Basis.IDENTITY, mast + Vector3(0, 36.4, -0.4)), g.material(Color(1, 0.2, 0.15), 0.3, 0.0, 1.0))
	g.commit(self, 520.0)
	_take(Isla.SUMMIT, 26.0)
	# Barandal del mirador
	var rail := GeoBatch.new()
	var iron := rail.material(Color(0.18, 0.2, 0.22), 0.5, 0.5)
	for k in 48:
		var angle := TAU * k / 48.0
		var p := Isla.SUMMIT + Vector2.from_angle(angle) * 39.0
		# La Calzada del Mirador cruza el barandal: ahí no lleva postes
		if StreetPlan.street_distance(p) < 8.0:
			continue
		var y := CityGrid.ground_y(p.x, p.y)
		rail.box(Vector3(0.08, 1.1, 0.08), Transform3D(Basis.IDENTITY, Vector3(p.x, y + 0.55, p.y)), iron)
	rail.commit(self, 140.0)


func _lighthouse() -> void:
	var g := GeoBatch.new()
	var white := g.material(Color(0.95, 0.94, 0.9))
	var red := g.material(Color(0.72, 0.18, 0.16))
	var glass := g.material(Color(1.0, 0.92, 0.7), 0.3, 0.0, 1.5)
	var base := _on_ground(Isla.LIGHTHOUSE)
	# Torre octagonal de piedra, galería, linterna y casa del farero
	for s in 5:
		var r0 := 3.6 - s * 0.35
		var r1 := 3.6 - (s + 1) * 0.35
		g.cyl(r1, r0, 4.0, Transform3D(Basis.IDENTITY, base + Vector3(0, 2.0 + s * 4.0, 0)), white if s % 2 == 0 else red, 8, true)
	g.cyl(2.6, 2.6, 0.4, Transform3D(Basis.IDENTITY, base + Vector3(0, 20.2, 0)), red, 8)
	g.cyl(1.4, 1.4, 2.6, Transform3D(Basis.IDENTITY, base + Vector3(0, 21.7, 0)), glass, 8)
	g.cyl(0.2, 1.8, 1.6, Transform3D(Basis.IDENTITY, base + Vector3(0, 23.8, 0)), red, 8)
	g.box(Vector3(8, 4.2, 6), Transform3D(Basis.IDENTITY, base + Vector3(-7.5, 2.1, 0)), white, true)
	g.prism(Vector3(8.6, 2.2, 6.6), Transform3D(Basis(Vector3.UP, PI * 0.5), base + Vector3(-7.5, 5.3, 0)), red)
	var instance := g.commit(self, 600.0)
	instance.material_override = _triplanar(EDIFICIOS + "T_Trim_BaseColor.png", 2.0, 0.7)
	instance.material_override.set_shader_parameter("roughness_value", 0.6)
	_take(Isla.LIGHTHOUSE, 14.0)
	var beam := OmniLight3D.new()
	beam.light_color = Color(1.0, 0.9, 0.65)
	beam.omni_range = 22.0
	beam.light_energy = 1.5
	beam.position = base + Vector3(0, 21.7, 0)
	add_child(beam)


## Playa Bruma: muelle de paseo, casetas de salvavidas y bancas frente al mar
## Barcos del Ships Pack: un crucero atracado en el muelle de carga, lanchas en los muelles de madera
## y botes varados en la playa
func _boats() -> void:
	const BARCOS := "res://assets/isla/barcos/"
	var cruise := _mesh(BARCOS + "CruiseShip.glb")
	if cruise != null:
		# El crucero va de costado contra el muelle, con la proa hacia el oriente
		var scale := 5.0
		var beam := cruise.get_aabb().size.x * scale
		var spot := Vector2(1206.0, Isla.DOCK_Z - beam * 0.5 - 3.0)
		var ok := true
		for dx: float in [-46.0, 0.0, 46.0]:
			for dz: float in [-beam * 0.5, beam * 0.5]:
				if not Isla.is_water(spot + Vector2(dx, dz)):
					ok = false
		if ok:
			var basis := Basis(Vector3.UP, PI * 0.5).scaled(Vector3.ONE * scale)
			var origin := Vector3(spot.x, Isla.SEA_Y - 3.2, spot.y) - basis * Vector3(0, 0, cruise.get_aabb().get_center().z)
			_float(cruise, Transform3D(basis, origin), 1200.0, 0.25)
			var size := cruise.get_aabb().size * scale
			_solid(Vector3(size.z, size.y, size.x), Transform3D(Basis.IDENTITY, Vector3(spot.x, Isla.SEA_Y + size.y * 0.5 - 3.2, spot.y)))
	# Lanchas amarradas a los costados de los muelles de madera
	var small := ["Boat", "BoatWSail", "Lifeboat"]
	var sizes := {"Boat": 9.0, "BoatWSail": 8.0, "Lifeboat": 7.0}
	var k := 0
	for pier_x: float in [905.0, 985.0, 1065.0, 1145.0]:
		for side: float in [-1.0, 1.0]:
			for t: float in [-14.0, -32.0]:
				k += 1
				if (k * 7) % 5 == 0:
					continue
				var model: String = small[k % small.size()]
				var mesh := _mesh(BARCOS + model + ".glb")
				var spot := Vector2(pier_x + side * 7.4, Isla.DOCK_Z + t)
				if mesh == null or not Isla.is_water(spot) or not _free(spot, 2.0):
					continue
				var yaw := _rng.randf_range(-0.08, 0.08) + (PI if k % 2 == 0 else 0.0)
				var basis := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * float(sizes[model]))
				_float(mesh, Transform3D(basis, Vector3(spot.x, Isla.SEA_Y - 0.3, spot.y)), 260.0, 1.0)
				_take(spot, 2.0)
	# Botes de remo varados en la arena de Playa Bruma
	var rowboat := _mesh(BARCOS + "Boat.glb")
	if rowboat != null:
		for x: float in [884.0, 930.0, 948.0, 968.0, 1012.0, 1046.0, 1160.0, 1188.0, 1220.0]:
			for z in range(220, 340, 2):
				var p := Vector2(x, float(z))
				if Isla.shore(p) < 6.0 and Isla.shore(p) > 2.0 and _free(p, 2.5) and StreetPlan.street_distance(p) > 10.0:
					var basis := Basis(Vector3.UP, _rng.randf_range(-0.6, 0.6)).rotated(Vector3.FORWARD, 0.08).scaled(Vector3.ONE * 11.0)
					_place("bote_playa", rowboat, Transform3D(basis, _on_ground(p, 0.45)), 160.0)
					_take(p, 3.0)
					break


func _beach() -> void:
	var g := GeoBatch.new()
	var concrete := g.material(Color(0.86, 0.85, 0.82))
	var rail := g.material(Color(0.93, 0.94, 0.95), 0.4, 0.4)
	var lamp := g.material(Color(1.0, 0.88, 0.6), 0.3, 0.0, 1.0)
	# El muelle arranca donde la arena llega a la altura de la losa
	var deck_y := 2.0
	var start := Vector2(1100, 286)
	for z in range(272, 330):
		if CityGrid.ground_y(1100.0, float(z)) >= deck_y - 0.2:
			start.y = z
	var length := 66.0
	var base := Vector3(start.x, deck_y, start.y)
	g.box(Vector3(6.0, 0.5, length), Transform3D(Basis.IDENTITY, base + Vector3(0, 0, length * 0.5)), concrete, true)
	g.box(Vector3(16.0, 0.5, 12.0), Transform3D(Basis.IDENTITY, base + Vector3(0, 0, length + 5.0)), concrete, true)
	for t in range(0, int(length) + 12, 8):
		var floor_y := CityGrid.ground_y(start.x, start.y + t)
		for side: float in [-1.0, 1.0]:
			var x := side * (2.6 if t <= length else 7.2)
			g.cyl(0.35, 0.4, deck_y - floor_y + 1.0, Transform3D(Basis.IDENTITY, Vector3(start.x + x, (deck_y + floor_y) * 0.5 - 0.5, start.y + t)), concrete, 8, true)
	for side: float in [-1.0, 1.0]:
		g.box(Vector3(0.12, 1.0, length), Transform3D(Basis.IDENTITY, base + Vector3(side * 2.9, 0.75, length * 0.5)), rail, true)
		for t in range(6, int(length), 18):
			g.box(Vector3(0.16, 4.6, 0.16), Transform3D(Basis.IDENTITY, base + Vector3(side * 2.9, 2.55, t)), rail)
			g.box(Vector3(0.6, 0.2, 0.6), Transform3D(Basis.IDENTITY, base + Vector3(side * 2.9, 4.9, t)), lamp)
	var pier := g.commit(self, 260.0)
	pier.material_override = _triplanar(EDIFICIOS + "T_Concrete_BaseColor.png", 2.5)
	_take(start + Vector2(0, length * 0.5), 10.0)
	# Casetas de salvavidas sobre patas, de madera pintada
	var huts := GeoBatch.new()
	var wood := huts.material(Color(0.95, 0.93, 0.88))
	var red := huts.material(Color(0.78, 0.2, 0.17))
	for x: float in [990.0, 1215.0]:
		var p := Vector2(x, 0.0)
		# Sobre la arena, entre el circuito y el agua
		var best := 0.0
		for z in range(250, 340, 2):
			if Isla.shore(Vector2(x, z)) > 6.0:
				best = z
		p.y = best - 2.0
		var floor := _on_ground(p)
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			huts.box(Vector3(0.2, 2.6, 0.2), Transform3D(Basis.IDENTITY, floor + Vector3(c.x * 1.2, 1.3, c.y * 1.2)), wood, true)
		huts.box(Vector3(2.8, 2.0, 2.8), Transform3D(Basis.IDENTITY, floor + Vector3(0, 3.6, 0)), wood, true)
		huts.prism(Vector3(3.4, 1.0, 3.4), Transform3D(Basis.IDENTITY, floor + Vector3(0, 5.1, 0)), red)
		huts.box(Vector3(2.0, 0.5, 0.1), Transform3D(Basis.IDENTITY, floor + Vector3(0, 3.9, 1.42)), red)
		_take(p, 3.0)
	huts.commit(self, 200.0)


# --- Árboles, rocas y faroles -------------------------------------------------------------

## Especies propias de la isla, que la ciudad no usa: abedules de corteza blanca (verdes y dorados
## de otoño), abetos de follaje azul oscuro, árboles secos en el acantilado y, en lugar de los
## arbustos de los jardines de la ciudad, matas y pasto de costa de follaje plateado.
var _kits := KitBatch.new()


func _kit_tree(model: String) -> String:
	var n := absi(hash(model)) + _rng.randi()
	if model.begins_with("Bush") or model.begins_with("Fern"):
		return ["isla_mata_1", "isla_mata_2", "isla_mata_flor", "isla_pasto", "isla_mata_1"][n % 5]
	if model.contains("Pine"):
		return ["isla_abeto_1", "isla_abeto_2", "isla_abeto_3", "isla_abeto_5"][n % 4]
	if model.begins_with("Dead"):
		return ["isla_seco_1", "isla_seco_2", "isla_seco_3", "isla_seco_5", "isla_seco_7"][n % 5]
	if n % 5 < 2:
		return "isla_abedul_oro_%d" % (1 + n % 5)
	return "isla_abedul_%d" % (1 + (n / 5) % 5)


func _tree(model: String, p: Vector2, scale := 1.0, _draw := 130.0) -> void:
	var id := _kit_tree(model)
	if not KitCatalog.has(id) or StreetPlan.street_distance(p) < 8.0:
		return
	var s := clampf(scale, 0.7, 1.2) * _rng.randf_range(0.85, 1.15)
	# Las matas son más bajas que los arbustos que reemplazan
	if id.begins_with("isla_mata") or id == "isla_pasto":
		s *= 1.35
	var planted := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * s), _on_ground(p, 0.1))
	# En una pendiente tan fuerte que el pie quedaría colgado más de 2 m no se planta
	if KitBatch.footing_drop(id, planted) > 2.0:
		return
	_kits.add(id, KitBatch.settle(id, planted, 2.0))
	registry.append({"tipo": "arbol", "nombre": id, "p": p, "r": 0.6})
	_take(p, 1.5)


func _nature() -> void:
	# Bosque en el cerro: más pinos arriba, más fresnos y abedules en la falda
	var placed := 0
	var tries := 0
	var wanted := 520
	while placed < wanted and tries < wanted * 8:
		tries += 1
		var p := Vector2(_rng.randf_range(1040, 1460), _rng.randf_range(-260, 320))
		var s := Isla.shore(p)
		if s < 10.0:
			continue
		var area := Isla.zone(p)
		if area == Isla.DISTRITO or area == Isla.MUELLES:
			continue
		if StreetPlan.street_distance(p) < 11.0 or not _free(p, 2.0):
			continue
		var y := CityGrid.ground_y(p.x, p.y)
		var n := CityTerrain.normal_at(p.x, p.y)
		if n.y < 0.72:
			continue
		var high := smoothstep(14.0, 44.0, y)
		var model: String
		if area == Isla.TERRAZAS and _rng.randf() < 0.75:
			continue
		if _rng.randf() < 0.22:
			model = BUSHES[_rng.randi() % BUSHES.size()]
		elif _rng.randf() < high:
			model = FOREST[5 + _rng.randi() % 7]
		else:
			model = FOREST[_rng.randi() % FOREST.size()]
		_tree(model, p, 1.0 if model.begins_with("Giant") else 1.2)
		placed += 1
	# Árboles secos torcidos por el viento en la orilla del acantilado
	for k in 60:
		var p := Isla.CENTER + Vector2.from_angle(_rng.randf_range(-1.4, 1.6)) * _rng.randf_range(250.0, 300.0)
		var s := Isla.shore(p)
		if s < 8.0 or s > 30.0 or StreetPlan.street_distance(p) < 10.0 or not _free(p, 3.0):
			continue
		if Isla.zone(p) == Isla.MUELLES or Isla.zone(p) == Isla.DISTRITO:
			continue
		_tree("DeadTree", p, 1.0)
	# Rocas en el acantilado y en la playa
	for k in 70:
		var angle := _rng.randf_range(-1.4, 1.6)
		var r := 290.0 + _rng.randf_range(0.0, 40.0)
		var p := Isla.CENTER + Vector2.from_angle(angle) * r
		var s := Isla.shore(p)
		if s < -6.0 or s > 14.0 or StreetPlan.street_distance(p) < 10.0:
			continue
		# El muelle y el malecón son de concreto, sin rocas encima
		if Isla.zone(p) == Isla.MUELLES or Isla.zone(p) == Isla.DISTRITO or not _free(p, 3.0):
			continue
		var model: String = ROCKS[_rng.randi() % ROCKS.size()]
		var mesh := _mesh(ARBOLES + model + ".gltf")
		var size := _rng.randf_range(1.4, 3.2)
		# En la pendiente del acantilado la roca se hunde hasta el punto más bajo bajo ella,
		# así no queda una orilla colgando sobre el talud
		var extent := mesh.get_aabb().size if mesh != null else Vector3.ONE
		var reach := maxf(extent.x, extent.z) * 0.5 * size * 0.75
		var low := CityGrid.ground_y(p.x, p.y)
		for k2 in 8:
			var q := p + Vector2.from_angle(TAU * k2 / 8.0) * reach
			low = minf(low, CityGrid.ground_y(q.x, q.y))
		if CityGrid.ground_y(p.x, p.y) - low > maxf(extent.y * size * 0.8, 1.0):
			continue
		_place(model, mesh, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * size), Vector3(p.x, low - 0.4, p.y)), 220.0)


func _lamps() -> void:
	var mesh := _mesh("res://assets/isla/calle/Streetlight_Double.glb")
	var single := _mesh("res://assets/isla/calle/Streetlight_Single.glb")
	if mesh == null:
		return
	# Faroles dobles en el camellón del distrito y sencillos en las terrazas
	for i in Isla.DISTRICT_X.size():
		for j in Isla.DISTRICT_Z.size() - 1:
			var x: float = Isla.DISTRICT_X[i]
			var z := lerpf(Isla.DISTRICT_Z[j], Isla.DISTRICT_Z[j + 1], 0.5)
			for side: float in [-1.0, 1.0]:
				var p := Vector2(x + side * 8.0, z)
				_place("farol_doble", mesh, Transform3D(Basis(Vector3.UP, PI * 0.5 * side), _on_ground(p)), 150.0)
	# Semáforos en las esquinas del distrito y jardineras con arbustos
	var signal_mesh := _mesh("res://assets/isla/calle/TrafficLight.glb")
	var planter := _mesh("res://assets/isla/piezas/Prop_Planter_Single.gltf")
	for i in Isla.DISTRICT_X.size():
		for j in Isla.DISTRICT_Z.size():
			var c := Vector2(Isla.DISTRICT_X[i], Isla.DISTRICT_Z[j])
			var setback := 9.4 if c.y in Isla.AVENUE_ROWS else 7.4
			for k in 2:
				var corner := c + Vector2(8.4, setback) * (1 if k == 0 else -1)
				# El poste va en la banqueta: se aleja de la esquina hasta salir de la calzada
				var push := (corner - c).normalized()
				for step in 8:
					if StreetPlan.street_distance(corner) >= 7.6:
						break
					corner += push * 0.5
				if signal_mesh != null and Isla.zone(corner) == Isla.DISTRITO and StreetPlan.street_distance(corner) >= 7.4:
					_place("semaforo", signal_mesh, Transform3D(Basis(Vector3.UP, PI * 0.5 * (k * 2 + 1)), _on_ground(corner)), 140.0)
			for k in 4:
				var spot := c + Vector2(11.5 if k % 2 == 0 else -11.5, 9.6 if k < 2 else -9.6)
				if planter != null and Isla.zone(spot) == Isla.DISTRITO and _free(spot, 0.8) and StreetPlan.street_distance(spot) >= 8.2:
					_place("jardinera", planter, Transform3D(Basis.IDENTITY, _on_ground(spot)), 110.0, false)
					_tree(BUSHES[(i + j + k) % BUSHES.size()], spot + Vector2(0, 0), 0.7, 100.0)
	if single == null:
		return
	for ring: PackedVector2Array in Isla.rings:
		for i in range(0, ring.size() - 1, 2):
			var a := ring[i]
			var b := ring[i + 1]
			var dir := (b - a).normalized()
			var p := (a + b) * 0.5 + Vector2(-dir.y, dir.x) * 7.6
			if _free(p, 1.2):
				_place("farol_terraza", single, Transform3D(Basis(Vector3.UP, atan2(dir.y, -dir.x)), _on_ground(p)), 120.0)


func _signs() -> void:
	var welcome := Label3D.new()
	welcome.text = "ISLA PLATA\nDISTRITO PLATA"
	welcome.font_size = 64
	welcome.pixel_size = 0.018
	welcome.modulate = Color("e9edf2")
	welcome.outline_modulate = Color("2b2f3a")
	welcome.outline_size = 12
	var at := Vector2(838, -69)
	welcome.position = _on_ground(at) + Vector3(0, 6.0, 0)
	welcome.rotation.y = -PI * 0.5
	add_child(welcome)
	var g := GeoBatch.new()
	var board := g.material(Color(0.2, 0.22, 0.28))
	var post := g.material(Color(0.55, 0.57, 0.6), 0.4, 0.5)
	g.box(Vector3(0.25, 3.0, 10.4), Transform3D(Basis.IDENTITY, welcome.position + Vector3(0.15, 0, 0)), board)
	for side: float in [-1.0, 1.0]:
		g.box(Vector3(0.35, 7.6, 0.35), Transform3D(Basis.IDENTITY, _on_ground(at + Vector2(0.15, side * 5.4)) + Vector3(0, 3.5, 0)), post, true)
	g.commit(self, 200.0)


# --- Lotes --------------------------------------------------------------------------------

func _commit() -> void:
	_kits.sector_size = 104.0
	# El bosque del cerro se ve desde lejos: los árboles de la isla llegan más lejos que los de la ciudad
	_kits.commit(self, 230.0, 260.0)
	if _plinths != null:
		var plinth := MeshInstance3D.new()
		plinth.mesh = _plinths.commit()
		plinth.material_override = _triplanar(IslaTaller.SUP + "mamposteria_diff.jpg", 2.4)
		add_child(plinth)
	for id: Array in _merged:
		var merged := ArrayMesh.new()
		var tools: Dictionary = _merged[id]
		for material: Material in tools:
			(tools[material] as SurfaceTool).commit(merged)
			merged.surface_set_material(merged.get_surface_count() - 1, material)
		var block := MeshInstance3D.new()
		block.mesh = merged
		block.visibility_range_end = float(id[1])
		block.visibility_range_end_margin = 12.0
		add_child(block)
	_merged.clear()
	for id: Array in _batches:
		var entry: Array = _batches[id]
		var placements: Array = entry[1]
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = entry[0]
		batch.instance_count = placements.size()
		for i in placements.size():
			batch.set_instance_transform(i, placements[i])
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = batch
		instance.visibility_range_end = entry[2]
		instance.visibility_range_end_margin = 12.0
		if not entry[3]:
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(instance)
	_batches.clear()


## Vistas para revisar la isla con _perf/isla_shots.tscn
func views(set_name: String) -> Array:
	var b := Isla.BRIDGE_START
	match set_name:
		"puente":
			return [
				["puente_desde_ciudad", Vector3(400, 14, -118), Vector3(700, 10, b.y)],
				["puentes_los_dos", Vector3(560, 150, 330), Vector3(700, 0, -60)],
				["puente_sur_isla", _on_ground(Vector2(880, 166)) + Vector3(0, 9, 0), Vector3(700, 6, Isla.SOUTH_Z)],
				["puente_norte_isla", _on_ground(Vector2(858, -132)) + Vector3(0, 26, 0), Vector3(800, 6, b.y)],
				["puente_norte_llegada", Vector3(770, Isla.bridge_y(770) + 3.0, b.y + 3.0), Vector3(850, 9, b.y)],
				["puente_sur_llegada", Vector3(770, Isla.bridge_y(770) + 3.0, Isla.SOUTH_Z + 3.0), Vector3(850, 9, Isla.SOUTH_Z)],
				["puente_sur_ciudad", Vector3(396, 14, 190), Vector3(560, 8, Isla.SOUTH_Z)],
				["plaza_a_marina", _on_ground(Vector2(864, -36)) + Vector3(0, 3, 0), Vector3(760, 6, 20)],
				["puente_lado", Vector3(620, 6, b.y + 112.0), Vector3(620, 12, b.y)],
				["puente_losa", Vector3(560, Isla.bridge_y(560) + 2.0, b.y + 6.0), Vector3(900, 8, b.y)],
				["isla_aerea", Vector3(700, 220, 300), Vector3(1120, 10, 0)],
			]
		"arboles":
			return [["distrito_avenida", _on_ground(Vector2(936, 96)) + Vector3(0, 2.2, 0), _on_ground(Vector2(936, -140)) + Vector3(0, 10, 0)], ["distrito_avenida2", _on_ground(Vector2(1004, -96)) + Vector3(0, 2.2, 0), _on_ground(Vector2(1004, 90)) + Vector3(0, 10, 0)], ["arbol_parque", _on_ground(Vector2(1000, 0)) + Vector3(0, 3, 0), _on_ground(Vector2(1035, -8)) + Vector3(0, 4, 0)], ["arbol_cerro", _on_ground(Isla.polar(120, 20)) + Vector3(0, 3, 0), _on_ground(Isla.polar(80, 40)) + Vector3(0, 6, 0)], ["arbol_playa", _on_ground(Vector2(930, 150)) + Vector3(0, 2.5, 0), _on_ground(Vector2(960, 135)) + Vector3(0, 4, 0)]]
		"revision":
			return [["mar_cerca", Vector3(700, 6, 40), Vector3(760, 0, 0)], ["malecon", _on_ground(Vector2(826, 20)) + Vector3(0, 1.7, 0), _on_ground(Vector2(826, -40)) + Vector3(0, 2, 0)], ["malecon_ciudad", Vector3(560, 18, 60), Vector3(840, 8, -20)], ["gruas", Vector3(1060, 14, -250), Vector3(1070, 22, -320)], ["crucero", Vector3(1150, 45, -210), Vector3(1206, 5, -330)], ["lanchas", Vector3(1000, 5, -290), Vector3(985, 0, -330)], ["botes_playa", Vector3(950, 22, 150), Vector3(990, 0, 240)], ["norte_bajo", Vector3(960, 70, -340), Vector3(980, 0, -170)], ["cuna", Vector3(990, 45, 130), Vector3(1090, 0, -20)], ["sur", Vector3(900, 40, 200), Vector3(940, 0, 90)]]
		"juego":
			# A la altura de la cámara del juego detrás del coche (unos 3.5 m), por las calles
			var cam := func(from: Vector2, to: Vector2) -> Array:
				return [_on_ground(from) + Vector3(0, 3.6, 0), _on_ground(to) + Vector3(0, 2.0, 0)]
			var list := []
			var spots := [
				["terraza_baja_a", Isla.polar(214, 150), Isla.polar(214, 175)],
				["terraza_baja_b", Isla.polar(214, 205), Isla.polar(214, 185)],
				["terraza_media_a", Isla.polar(161, 160), Isla.polar(161, 185)],
				["terraza_media_b", Isla.polar(161, 240), Isla.polar(161, 215)],
				["terraza_alta", Isla.polar(109, 175), Isla.polar(109, 205)],
				["escalinata_cruce", Isla.polar(185, 196), Isla.polar(160, 196)],
				["escalinata_subida", Isla.polar(214, 232), Isla.polar(175, 232)],
				["cumbre_obs", Isla.SUMMIT + Vector2(-45, 6), Isla.SUMMIT],
				["cumbre_obs_lado", Isla.SUMMIT + Vector2(10, 32), Isla.SUMMIT],
				["almacenes_calle", Vector2(940, -238), Vector2(1040, -238)],
				["contenedores", Vector2(1000, -262), Vector2(1060, -275)],
				["distrito_av", Vector2(930, 40), Vector2(930, -60)],
				["distrito_cruce", Vector2(1010, -110), Vector2(1010, -20)],
				["distrito_puente", Vector2(860, -52), Vector2(1000, -52)],
				["hoteles", Vector2(880, 100), Vector2(960, 105)],
				["playa_calle", Vector2(1080, 220), Vector2(1140, 250)],
				["malecon_bancas", Vector2(Isla.SEAWALL_X + 5.0, 30), Vector2(Isla.SEAWALL_X + 5.0, -10)],
			]
			for spot: Array in spots:
				var pair: Array = cam.call(spot[1], spot[2])
				list.append([spot[0], pair[0], pair[1]])
			var stair := Isla.polar(195.0, 232.0)
			list.append(["escalinata_alto", _on_ground(Isla.polar(195.0, 250.0)) + Vector3(0, 25, 0), _on_ground(stair)])
			return list
		"planta":
			return [["planta_distrito", Vector3(960, 320, -20), Vector3(960, 0, -60)], ["planta_isla", Vector3(1140, 700, 40), Vector3(1140, 0, -10)]]
		"losa":
			var y := Isla.bridge_y(600.0)
			return [["losa_cerca", Vector3(600, y + 4.0, b.y), Vector3(612, y, b.y)], ["losa_media", Vector3(600, y + 1.6, b.y + 4.0), Vector3(640, y, b.y)]]
		"barrios":
			return [
				["distrito_calle", _on_ground(Vector2(890, -40)) + Vector3(0, 1.7, 0), _on_ground(Vector2(890, -150)) + Vector3(0, 8, 0)],
				["distrito_alto", Vector3(760, 70, -160), Vector3(950, 10, -20)],
				["almacenes", _on_ground(Vector2(960, -238)) + Vector3(0, 2.0, 0), _on_ground(Vector2(1100, -238)) + Vector3(0, 4, 0)],
				["terrazas", _on_ground(Isla.polar(160, 190)) + Vector3(0, 2.0, 0), _on_ground(Isla.polar(160, 230)) + Vector3(0, 3, 0)],
				["terrazas_alto", Vector3(Isla.polar(320, 165).x, 95, Isla.polar(320, 165).y), Vector3(Isla.PEAK.x, 20, Isla.PEAK.y)],
				["cumbre", _on_ground(Isla.polar(60, 200)) + Vector3(0, 3, 0), _on_ground(Isla.SUMMIT) + Vector3(0, 8, 0)],
				["faro", _on_ground(Vector2(1395, 30)) + Vector3(0, 3, 0), _on_ground(Isla.LIGHTHOUSE) + Vector3(0, 10, 0)],
				["playa", Vector3(1000, 6, 330), Vector3(1150, 4, 260)],
				["inicio_ciudad", CityGrid.lift(Vector3(0, 1.7, 26)) + Vector3(0, 1.0, 0), CityGrid.lift(Vector3(0, 1.7, -60))],
				["bodegas", _on_ground(Vector2(1120, -238)) + Vector3(0, 2.0, 6), _on_ground(Vector2(1180, -250)) + Vector3(0, 6, 0)],
				["distrito_esquina", _on_ground(Vector2(940, 8)) + Vector3(0, 2.0, 0), _on_ground(Vector2(990, -60)) + Vector3(0, 12, 0)],
			]
	return []
