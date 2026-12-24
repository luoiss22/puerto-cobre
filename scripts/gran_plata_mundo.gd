extends Node3D

## Dibuja la Isla Amurallada (ver scripts/gran_plata.gd): suelo con tres niveles de detalle, colisión,
## calles pintadas, puente, laguna, árboles y tráfico. Mismo sistema y mismo shader que ensanche_mundo.gd,
## pero las mallas se arman entre todos los núcleos porque es el terreno más grande del juego.

const JuntaLejos := preload("res://scripts/junta_lejos.gd")
const Horneado := preload("res://scripts/horneado.gd")
const SHADER: Shader = preload("res://shaders/ensanche_terreno.gdshader")
const FUENTE := "res://scripts/gran_plata_mundo.gd"
const CAR_SCENE: PackedScene = preload("res://scenes/car.tscn")
## Qué coches andan en cada rumbo (ver TRANSITO en gran_plata.gd)
const FLOTA := {
	"ciudad": ["blue-sedan-car", "yellow-taxi-cab", "brown-hatchback-car", "compact-cargo-van", "compacto", "suv", "yellow-taxi-cab", "electrico"],
	"lujo": ["sedan_sport", "yellow-taxi-cab", "limusina", "grand-tourer", "suv", "electrico", "cobre_gt"],
	"carga": ["camion", "pickup", "compact-cargo-van", "camion", "brown-hatchback-car", "muscle-coupe"],
	"campo": ["pickup", "blue-sedan-car", "pickup_todoterreno", "compact-cargo-van", "boxy-off-roader", "camion"],
}
const SECTOR := 64
const LOD_STEPS := [1, 2, 4]
const LOD_RANGES := [0.0, 420.0, 950.0, 0.0]
## Metros por punto en la pintura de las calles
const PASO_VIA := 2.0
const SKIRT := 6.0
const ROAD_FAR := 14.0
const BOSQUE := ["pino_1", "pino_2", "pino_3"]
const LLANO := ["fresno_3", "fresno_4", "fresno_5", "tabachin_3", "tabachin_5"]

var _masks := PackedColorArray()
var _mask_count := Vector2i.ZERO
var _road_texture: ImageTexture
var _alturas := PackedFloat32Array()
var _cuenta := Vector2i.ZERO
var _rng := RandomNumberGenerator.new()
var triangles := 0
var sembrados := 0


func build() -> void:
	_rng.seed = 7741
	_alturas = GranPlata.heights()
	_cuenta = GranPlata.cache_count()
	_paint()
	_collision()
	_terrain()
	_puente()
	_agua()
	_arboles()
	_trafico()


# --- Calles y máscaras --------------------------------------------------------------------

func _paint() -> void:
	var saved := Horneado.leer("suelo_gran_plata", FUENTE)
	var image: Image
	if saved.size() == 4:
		_masks = saved[0]
		_mask_count = saved[1]
		var size: Vector2i = saved[2]
		image = Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBH, saved[3])
	else:
		_paint_masks()
		image = _paint_roads()
		Horneado.guardar("suelo_gran_plata", [_masks, _mask_count, image.get_size(), image.get_data()], FUENTE)
	_road_texture = ImageTexture.create_from_image(image)


## Textura de 2 m: r = distancia al eje en metros de avenida, g = la misma con signo para la raya
## del centro, b = clase de piso (0 asfalto, 3 losa)
func _paint_roads() -> Image:
	var origin := GranPlata.BOUNDS.position
	var size := Vector2i(GranPlata.BOUNDS.size / PASO_VIA) + Vector2i.ONE
	var fila := PackedFloat32Array()
	for i in size.x:
		fila.append_array([ROAD_FAR, 3.0, 0.0])
	var texels := PackedFloat32Array()
	for i in size.y:
		texels.append_array(fila)
	# Primero el asfalto: donde lo cruza una calle de losa, manda él y la orilla queda pareja
	var orden: Array[int] = []
	var despues: Array[int] = []
	var ramas := {}
	for index in range(GranPlata.tramos.x, GranPlata.tramos.y):
		if StreetPlan.flags[index] & StreetPlan.DECK:
			continue
		if GranPlata.piso(index) == Ensanche.Piso.ASFALTO:
			orden.append(index)
			var e := StreetPlan.segments[index]
			for q: Vector2 in [Vector2(e.x, e.y), Vector2(e.z, e.w)]:
				ramas[q] = int(ramas.get(q, 0)) + 1
		else:
			despues.append(index)
	orden.append_array(despues)
	var asfalto := PackedByteArray()
	asfalto.resize(size.x * size.y)
	for index in orden:
		var edge := StreetPlan.segments[index]
		var a := Vector2(edge.x, edge.y)
		var b := Vector2(edge.z, edge.w)
		var half := StreetPlan.half_widths[index]
		var kind := float(GranPlata.piso(index))
		var reach := Vector2.ONE * (half + 7.0)
		var lo := Vector2i(((a.min(b) - reach - origin) / PASO_VIA).floor()).clamp(Vector2i.ZERO, size - Vector2i.ONE)
		var hi := Vector2i(((a.max(b) + reach - origin) / PASO_VIA).ceil()).clamp(Vector2i.ZERO, size - Vector2i.ONE)
		for row in range(lo.y, hi.y + 1):
			for col in range(lo.x, hi.x + 1):
				var p := origin + Vector2(col, row) * PASO_VIA
				var real := Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p)
				var d := real * StreetPlan.AVENIDA / half if real <= half else StreetPlan.AVENIDA + real - half
				var i := (row * size.x + col) * 3
				if kind == 0.0 and real <= half + PASO_VIA * 0.5:
					asfalto[i / 3] = 1
				elif kind != 0.0 and asfalto[i / 3] == 1:
					continue
				if d < texels[i]:
					texels[i] = d
					texels[i + 1] = clampf(d if (b - a).cross(p - a) >= 0.0 else -d, -3.0, 3.0)
					texels[i + 2] = kind
	# En los cruces de tres o más ramas se interrumpe la raya amarilla
	for q: Vector2 in ramas:
		if int(ramas[q]) < 3:
			continue
		var lo := Vector2i(((q - Vector2.ONE * 10.0 - origin) / PASO_VIA).ceil()).clamp(Vector2i.ZERO, size - Vector2i.ONE)
		var hi := Vector2i(((q + Vector2.ONE * 10.0 - origin) / PASO_VIA).floor()).clamp(Vector2i.ZERO, size - Vector2i.ONE)
		for row in range(lo.y, hi.y + 1):
			for col in range(lo.x, hi.x + 1):
				if (origin + Vector2(col, row) * PASO_VIA).distance_to(q) < 10.0:
					# 9 le avisa al shader que ahí no va raya
					texels[(row * size.x + col) * 3 + 1] = 9.0
	var image := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBF, texels.to_byte_array())
	image.convert(Image.FORMAT_RGBH)
	return image


## r = playa, g = campo de siembra, b = roca de la orilla, a = pasto verde
func _paint_masks() -> void:
	_mask_count = Vector2i((_cuenta.x - 1) / 2 + 1, (_cuenta.y - 1) / 2 + 1)
	var filas := []
	filas.resize(_mask_count.y)
	var turno := Mutex.new()
	var tarea := WorkerThreadPool.add_group_task(func(row: int) -> void:
		var fila := PackedColorArray()
		for col in _mask_count.x:
			fila.append(_mascara(GranPlata.BOUNDS.position + Vector2(col, row) * GranPlata.CACHE_CELL * 2.0))
		turno.lock()
		filas[row] = fila
		turno.unlock(), _mask_count.y, -1, true)
	WorkerThreadPool.wait_for_group_task_completion(tarea)
	for fila: PackedColorArray in filas:
		_masks.append_array(fila)


static func _mascara(p: Vector2) -> Color:
	var s := GranPlata.shore(p)
	if s < -30.0:
		return Color(0, 0, 0, 0)
	var laguna := GranPlata.laguna(p)
	var arena := GranPlata.playa(p) * (1.0 - smoothstep(40.0, 72.0, s))
	arena = maxf(arena, 1.0 - smoothstep(3.0, 11.0, absf(laguna + 2.0)))
	var roca := 1.0 - smoothstep(6.0, 34.0, s)
	var fuera := GranPlata.del_muro(0, p)
	var ciudad := GranPlata.del_muro(1, p)
	var centro := GranPlata.del_muro(2, p)
	# Al pie de los muros, tierra pisada con laja; en el centro, jardín regado
	var pisado := 0.0
	for d: float in [fuera, ciudad, centro]:
		pisado = maxf(pisado, smoothstep(-52.0, -42.0, d) * (1.0 - smoothstep(98.0, 108.0, d)))
	pisado = maxf(pisado, Ciudad.pisado(p))
	var jardin := 0.85 * (1.0 - smoothstep(-70.0, -50.0, centro))
	return Color(arena, maxf(siembra(p, fuera, ciudad, laguna), pisado), roca, maxf(jardin, pisado))


## Parcelas en casi toda la franja de los campos
static func siembra(p: Vector2, fuera: float, ciudad: float, laguna: float) -> float:
	var libre := smoothstep(-52.0, -64.0, fuera) * smoothstep(112.0, 126.0, ciudad) * smoothstep(50.0, 70.0, laguna)
	return libre * smoothstep(-0.55, -0.3, sin(p.x * 0.0061 + 0.7) + sin(p.y * 0.0073 - 1.2))


func _mask_at(col: int, row: int) -> Color:
	var c0 := col / 2
	var r0 := row / 2
	var c1 := mini(c0 + (col % 2), _mask_count.x - 1)
	var r1 := mini(r0 + (row % 2), _mask_count.y - 1)
	var w := _mask_count.x
	return (_masks[r0 * w + c0] + _masks[r0 * w + c1] + _masks[r1 * w + c0] + _masks[r1 * w + c1]) * 0.25


# --- Colisión y malla ---------------------------------------------------------------------

func _collision() -> void:
	var cell := GranPlata.CACHE_CELL
	var origin := GranPlata.BOUNDS.position
	var data := PackedFloat32Array()
	data.resize(_alturas.size())
	for i in _alturas.size():
		data[i] = (_alturas[i] + CityTerrain.COLLISION_LIFT) / cell
	var shape := HeightMapShape3D.new()
	shape.map_width = _cuenta.x
	shape.map_depth = _cuenta.y
	shape.map_data = data
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.scale = Vector3.ONE * cell
	collider.position = Vector3(origin.x + (_cuenta.x - 1) * cell * 0.5, 0.0, origin.y + (_cuenta.y - 1) * cell * 0.5)
	var body := StaticBody3D.new()
	body.name = "GranPlataSolida"
	body.add_child(collider)
	add_child(body)


func _material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("paving", preload("res://assets/city/coast/worn_asphalt_diff_4k.jpg"))
	m.set_shader_parameter("relief", preload("res://assets/city/coast/grass_ground_nor_gl_1k.jpg"))
	m.set_shader_parameter("grass", preload("res://assets/city/coast/grass_ground_diff_1k.jpg"))
	m.set_shader_parameter("sand", preload("res://assets/city/coast/sandy_gravel_diff_1k.jpg"))
	m.set_shader_parameter("rock", load("res://assets/isla/arboles/Rocks_Diffuse.png"))
	m.set_shader_parameter("strata", load("res://assets/isla_brasa/superficies/corte_diff.jpg"))
	m.set_shader_parameter("losa", preload("res://assets/isla_cardenillo/losa.jpg"))
	ColonialMundo.vestir_suelo(m)
	m.set_shader_parameter("sea_level", GranPlata.SEA_Y)
	m.set_shader_parameter("road_map", _road_texture)
	m.set_shader_parameter("road_step", PASO_VIA)
	m.set_shader_parameter("road_rect", Vector4(GranPlata.BOUNDS.position.x, GranPlata.BOUNDS.position.y, _road_texture.get_width(), _road_texture.get_height()))
	return m


func _terrain() -> void:
	var material := _material()
	var pedidos := []
	for row in range(0, _cuenta.y - 1, SECTOR):
		for col in range(0, _cuenta.x - 1, SECTOR):
			for level in LOD_STEPS.size():
				pedidos.append([Vector2i(col, row), Vector2i(mini(SECTOR, _cuenta.x - 1 - col), mini(SECTOR, _cuenta.y - 1 - row)), level])
	# Los hilos solo juntan números; las mallas se crean aquí
	var hechos := []
	hechos.resize(pedidos.size())
	var turno := Mutex.new()
	var tarea := WorkerThreadPool.add_group_task(func(k: int) -> void:
		var pedido: Array = pedidos[k]
		var arrays := _sector(pedido[0], pedido[1], LOD_STEPS[pedido[2]])
		turno.lock()
		hechos[k] = arrays
		turno.unlock(), pedidos.size(), -1, true)
	WorkerThreadPool.wait_for_group_task_completion(tarea)
	var lejanos: Array[MeshInstance3D] = []
	for k in pedidos.size():
		var arrays: Array = hechos[k]
		if arrays.is_empty():
			continue
		var level: int = pedidos[k][2]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		triangles += (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		var tile := MeshInstance3D.new()
		tile.name = "Suelo_%d_%d_%d" % [pedidos[k][0].x, pedidos[k][0].y, level]
		tile.mesh = mesh
		tile.material_override = material
		tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tile.visibility_range_begin = LOD_RANGES[level]
		tile.visibility_range_end = LOD_RANGES[level + 1]
		add_child(tile)
		if level == LOD_STEPS.size() - 1:
			lejanos.append(tile)
	JuntaLejos.suelos(self, lejanos, 400.0, 950.0)


## Un sector con celdas de `step` × 2 m, o vacío si todo es fondo del mar o le toca a Isla Plata
func _sector(start: Vector2i, cells: Vector2i, step: int) -> Array:
	var cell := GranPlata.CACHE_CELL
	var origin := GranPlata.BOUNDS.position
	var deep := GranPlata.SEA_Y - 2.5
	var hay := false
	for rz in range(start.y, start.y + cells.y + 1):
		for cx in range(start.x, start.x + cells.x + 1):
			if _alturas[rz * _cuenta.x + cx] >= deep:
				hay = true
				break
		if hay:
			break
	if not hay:
		return []
	var across := ceili(float(cells.x) / step)
	var down := ceili(float(cells.y) / step)
	var width := across + 1
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var grid := PackedFloat32Array()
	for r in down + 1:
		var rz := mini(start.y + r * step, start.y + cells.y)
		for c in width:
			var cx := mini(start.x + c * step, start.x + cells.x)
			var h := _alturas[rz * _cuenta.x + cx]
			var left := maxi(cx - step, 0)
			var right := mini(cx + step, _cuenta.x - 1)
			var up := maxi(rz - step, 0)
			var low := mini(rz + step, _cuenta.y - 1)
			var dx := (_alturas[rz * _cuenta.x + right] - _alturas[rz * _cuenta.x + left]) / (maxi(1, right - left) * cell)
			var dz := (_alturas[low * _cuenta.x + cx] - _alturas[up * _cuenta.x + cx]) / (maxi(1, low - up) * cell)
			vertices.append(Vector3(origin.x + cx * cell, h + CityTerrain.COLLISION_LIFT, origin.y + rz * cell))
			normals.append(Vector3(-dx, 1.0, -dz).normalized())
			colors.append(_mask_at(cx, rz))
			grid.append(h)
	for r in down:
		for c in across:
			var a := r * width + c
			if maxf(maxf(grid[a], grid[a + 1]), maxf(grid[a + width], grid[a + width + 1])) < deep:
				continue
			var medio := Vector2(vertices[a].x + vertices[a + width + 1].x, vertices[a].z + vertices[a + width + 1].z) * 0.5
			if not GranPlata.contains(medio):
				continue
			indices.append_array([a, a + 1, a + width, a + 1, a + width + 1, a + width])
	if indices.is_empty():
		return []
	# Faldón en la orilla del sector: tapa la rendija con un vecino de otro nivel de detalle
	var ring: Array[int] = []
	for c in width:
		ring.append(c)
	for r in range(1, down + 1):
		ring.append(r * width + across)
	for c in range(across - 1, -1, -1):
		ring.append(down * width + c)
	for r in range(down - 1, 0, -1):
		ring.append(r * width)
	var first := vertices.size()
	for k in ring:
		vertices.append(vertices[k] - Vector3(0, SKIRT, 0))
		normals.append(normals[k])
		colors.append(colors[k])
	for j in ring.size():
		var a := ring[j]
		var b := ring[(j + 1) % ring.size()]
		if grid[a] < deep and grid[b] < deep:
			continue
		if not GranPlata.contains(Vector2(vertices[a].x + vertices[b].x, vertices[a].z + vertices[b].z) * 0.5):
			continue
		var a2 := first + j
		var b2 := first + (j + 1) % ring.size()
		indices.append_array([a, b, b2, a, b2, a2, a, b2, b, a, a2, b2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays


# --- Puente y laguna ----------------------------------------------------------------------

func _puente() -> void:
	preload("res://scripts/brasa_taller.gd").prepare()
	var puente := preload("res://scripts/gran_plata_puente.gd").new()
	puente.asfalto()
	puente.raise(self, 2200.0, false)
	puente.levantar()
	puente.raise(self, 2200.0)
	var losa := ConcavePolygonShape3D.new()
	losa.backface_collision = true
	losa.set_faces(puente.tablero)
	var collider := CollisionShape3D.new()
	collider.shape = losa
	var body := StaticBody3D.new()
	body.name = "PuenteReal"
	body.add_child(collider)
	add_child(body)


func _agua() -> void:
	var agua := MeshInstance3D.new()
	agua.name = "LagunaDeLosCampos"
	var plano := PlaneMesh.new()
	plano.size = (GranPlata.LAGUNA_MEDIA + Vector2.ONE * 34.0) * 2.0
	agua.mesh = plano
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("2c5a5a")
	m.roughness = 0.06
	m.metallic = 0.25
	agua.material_override = m
	agua.position = Vector3(GranPlata._laguna.x, GranPlata.LAGUNA_Y, GranPlata._laguna.y)
	agua.rotation.y = -GranPlata.LAGUNA_ANGULO - PI * 0.5
	agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(agua)


# --- Árboles ------------------------------------------------------------------------------

## Pinos en las lomas de la ribera, arboledas en los campos y junto a la laguna, y hileras sueltas en
## la ciudad y el centro. Dejan libres las calles, la siembra y el lugar de los muros
func _arboles() -> void:
	var kits := KitBatch.new()
	kits.sector_size = 128.0
	var paso := 18.0
	var limites := GranPlata.BOUNDS.grow(-100.0)
	var x := limites.position.x
	while x < limites.end.x:
		var z := limites.position.y
		while z < limites.end.y:
			var p := Vector2(x + _rng.randf_range(-8.0, 8.0), z + _rng.randf_range(-8.0, 8.0))
			var suerte := _rng.randf()
			z += paso
			if suerte > 0.8 or not GranPlata.contains(p):
				continue
			var s := GranPlata.shore(p)
			if s < 26.0 or (s < 74.0 and GranPlata.playa(p) > 0.4):
				continue
			var fuera := GranPlata.del_muro(0, p)
			var ciudad := GranPlata.del_muro(1, p)
			var centro := GranPlata.del_muro(2, p)
			var tapa := false
			for d: float in [fuera, ciudad, centro]:
				tapa = tapa or (d > -46.0 and d < 104.0)
			if tapa:
				continue
			var mancha := sin(p.x * 0.017 + 2.0) * sin(p.y * 0.019) + 0.6 * sin(p.x * 0.041 - p.y * 0.033)
			var gana := 0.02
			if fuera > 0.0:
				gana = 0.12 + 0.68 * smoothstep(-0.3, 0.4, mancha)
			elif ciudad > 0.0:
				var agua := GranPlata.laguna(p)
				if agua < 12.0:
					continue
				gana = maxf(smoothstep(0.35, 0.9, mancha) * 0.75, 0.5 * (1.0 - smoothstep(14.0, 44.0, agua)))
				if siembra(p, fuera, ciudad, agua) > 0.3:
					gana = 0.015
			elif centro < 0.0:
				gana = 0.05 + 0.4 * smoothstep(0.2, 0.7, mancha)
				if p.distance_to(GranPlata.PLAZA) < 130.0:
					continue
			# En los distritos los árboles van con las casas
			if Ciudad.distrito(p) != "":
				continue
			if suerte > gana or StreetPlan.street_distance(p) < 13.0:
				continue
			var lista := BOSQUE if fuera > 0.0 else LLANO
			var id: String = lista[_rng.randi() % lista.size()]
			var base := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * _rng.randf_range(0.85, 1.25)), Vector3(p.x, CityGrid.ground_y(p.x, p.y), p.y))
			kits.add(id, KitBatch.settle(id, base), Color(0, 0, 0), true)
			sembrados += 1
		x += paso
	preload("res://scripts/ciudad_mundo.gd").apaga(kits.commit(self, 200.0, 380.0))


# --- Tráfico ------------------------------------------------------------------------------

func _trafico() -> void:
	var n := 0
	for item: Array in GranPlata.recorridos:
		var route := PackedVector3Array()
		for at: Vector2 in item[0]:
			route.append(CityGrid.lift(Vector3(at.x, 0.05, at.y)))
		for k in int(item[1]):
			var start := (route.size() * (k * 2 + 1)) / (int(item[1]) * 2)
			var previous := route[(start - 1 + route.size()) % route.size()]
			var direction := route[start] - previous
			direction.y = 0.0
			direction = direction.normalized()
			var middle := previous.lerp(route[start], 0.5)
			var car := CAR_SCENE.instantiate() as DriveableCar
			car.definition = load("res://assets/vehicles/%s.tres" % FLOTA[item[2]][n % FLOTA[item[2]].size()])
			car.traffic_route = route
			car.route_start_index = start
			car.transform = Transform3D(Basis(Vector3.UP, atan2(-direction.x, -direction.z)), CityGrid.lift(Vector3(middle.x, 0.3, middle.z)))
			get_parent().add_child(car)
			n += 1
