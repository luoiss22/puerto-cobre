extends Node3D

## Dibuja la tierra nueva del poniente y el norte (ver scripts/ensanche.gd): suelo con tres niveles
## de detalle, colisión, calles pintadas en el suelo y el tráfico que la recorre. Mismo sistema que
## el suelo de Isla Brasa.

const JuntaLejos := preload("res://scripts/junta_lejos.gd")
const Panoramica := preload("res://scripts/panoramica.gd")
const SHADER: Shader = preload("res://shaders/ensanche_terreno.gdshader")
const Horneado := preload("res://scripts/horneado.gd")
const FUENTE := "res://scripts/ensanche_mundo.gd"
const CAR_SCENE: PackedScene = preload("res://scenes/car.tscn")
const COCHES: Array[VehicleDefinition] = [
	preload("res://assets/vehicles/blue-sedan-car.tres"),
	preload("res://assets/vehicles/brown-hatchback-car.tres"),
	preload("res://assets/vehicles/compact-cargo-van.tres"),
	preload("res://assets/vehicles/yellow-taxi-cab.tres"),
]
const SECTOR := 64
const LOD_STEPS := [1, 2, 4]
## Qué piso manda en una bocacalle: asfalto, terracería, empedrado y losa
const RANGO := [3, 1, 2, 1]
const LOD_RANGES := [0.0, 260.0, 620.0, 0.0]
const SKIRT := 6.0
const ROAD_FAR := 14.0

var _masks := PackedColorArray()
var _mask_count := Vector2i.ZERO
var _road_texture: ImageTexture
var triangles := 0


func build() -> void:
	_paint()
	_collision()
	_terrain()
	var riscos := preload("res://scripts/riscos.gd").new()
	riscos.name = "Riscos"
	add_child(riscos)
	riscos.build()
	var presa := preload("res://scripts/presa_mundo.gd").new()
	presa.name = "Presa"
	add_child(presa)
	presa.build()
	preload("res://scripts/presa_salidas.gd").new().build(presa)
	_trafico()
	_paseantes()
	for car in Ensanche.estacionados:
		get_parent().add_child(car)


# --- Calles y máscaras --------------------------------------------------------------------

func _paint() -> void:
	var saved := Horneado.leer("suelo_ensanche", FUENTE)
	var image: Image
	if saved.size() == 4:
		_masks = saved[0]
		_mask_count = saved[1]
		var size: Vector2i = saved[2]
		image = Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBH, saved[3])
	else:
		_paint_masks()
		image = _paint_roads()
		Horneado.guardar("suelo_ensanche", [_masks, _mask_count, image.get_size(), image.get_data()], FUENTE)
	_road_texture = ImageTexture.create_from_image(image)


## Textura de 1 m: r = distancia al eje en metros de avenida, g = la misma con signo para la raya
## del centro, b = clase de piso (0 asfalto, 1 terracería, 2 empedrado, 3 losa)
func _paint_roads() -> Image:
	var origin := Ensanche.BOUNDS.position
	var size := Vector2i(Ensanche.BOUNDS.size) + Vector2i.ONE
	var texels := PackedFloat32Array()
	texels.resize(size.x * size.y * 3)
	for i in size.x * size.y:
		texels[i * 3] = ROAD_FAR
		texels[i * 3 + 1] = 3.0
	for index in range(Ensanche.tramos.x, Ensanche.tramos.y):
		# Los puentes llevan su propia calzada (presa_mundo.gd); solo se pintan sus dos apoyos
		if StreetPlan.flags[index] & StreetPlan.DECK and StreetPlan.flags[index - 1] & StreetPlan.flags[mini(index + 1, StreetPlan.flags.size() - 1)] & StreetPlan.DECK:
			continue
		var edge := StreetPlan.segments[index]
		var a := Vector2(edge.x, edge.y)
		var b := Vector2(edge.z, edge.w)
		var half := StreetPlan.half_widths[index]
		var kind := float(Ensanche.piso(index))
		var reach := Vector2.ONE * (half + 7.0)
		var lo := Vector2i((a.min(b) - reach - origin).floor()).clamp(Vector2i.ZERO, size - Vector2i.ONE)
		var hi := Vector2i((a.max(b) + reach - origin).ceil()).clamp(Vector2i.ZERO, size - Vector2i.ONE)
		for row in range(lo.y, hi.y + 1):
			for col in range(lo.x, hi.x + 1):
				var p := origin + Vector2(col, row)
				var real := Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p)
				var d := real * StreetPlan.AVENIDA / half if real <= half else StreetPlan.AVENIDA + real - half
				var i := (row * size.x + col) * 3
				# En una bocacalle manda la calle mayor (asfalto, luego empedrado): la otra llega a su orilla y no la corta
				var rango: int = RANGO[int(kind)]
				var antes: int = RANGO[int(texels[i + 2])]
				if texels[i] < StreetPlan.AVENIDA + 0.2 and rango != antes:
					if rango < antes:
						continue
					elif d < StreetPlan.AVENIDA + 0.2:
						texels[i] = INF
				if d < texels[i]:
					texels[i] = d
					texels[i + 1] = clampf(d if (b - a).cross(p - a) >= 0.0 else -d, -3.0, 3.0)
					texels[i + 2] = kind
	var image := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGBF, texels.to_byte_array())
	image.convert(Image.FORMAT_RGBH)
	return image


## r = playa, g = campo del valle, b = roca de los riscos, a = jardín de las casas
func _paint_masks() -> void:
	var count := Ensanche.cache_count()
	_mask_count = Vector2i((count.x - 1) / 2 + 1, (count.y - 1) / 2 + 1)
	_masks.resize(_mask_count.x * _mask_count.y)
	for row in _mask_count.y:
		for col in _mask_count.x:
			var p := Ensanche.BOUNDS.position + Vector2(col, row) * Ensanche.CACHE_CELL * 2.0
			_masks[row * _mask_count.x + col] = Color(0, 0, 0, 0)
			if not Ensanche.contains(p):
				continue
			var s := Ensanche.shore(p)
			var jardin := 0.0
			for lote: Array in Ensanche.lotes:
				var q := Ensanche.en_lote(lote, p)
				jardin = maxf(jardin, 1.0 - smoothstep(0.0, 7.0, maxf(absf(q.x) - 22.0, maxf(q.y - 20.0, -q.y - 23.0))))
			jardin = maxf(jardin, Panoramica.golf(p))
			var roca := Presa.roca(p)
			var valle := smoothstep(-190.0, -40.0, p.y) * (1.0 - smoothstep(-468.0, -456.0, p.x)) * smoothstep(58.0, 84.0, s) * smoothstep(24.0, 32.0, Presa.al_rio(p).x)
			# Campo y jardín a la vez es suelo de barrio: tierra barrida, laja y pasto pisado
			var barrio := _barrio(p, s)
			if Ensanche.PUEBLO.has_point(p):
				jardin = maxf(jardin, 1.0 - barrio)
				valle = minf(valle, barrio)
			_masks[row * _mask_count.x + col] = Color(Ensanche.playa(p) * (1.0 - smoothstep(40.0, 74.0, s)) * (1.0 - roca), maxf(valle * (1.0 - roca), barrio), maxf(roca, 1.0 - smoothstep(6.0, 34.0, s)) * (1.0 - barrio), maxf(jardin, barrio))


static func _barrio(p: Vector2, s: float) -> float:
	var q := (p - Ensanche.PUEBLO.get_center()).abs() - Ensanche.PUEBLO.size * 0.5
	var pueblo := (1.0 - smoothstep(-6.0, 6.0, maxf(q.x, q.y))) * smoothstep(14.0, 20.0, Presa.al_rio(p).x)
	# Tras las bardas del pueblo hay huertas y pasto; la tierra barrida queda junto a las calles y en manchas
	var verde := smoothstep(9.5, 13.0, StreetPlan.street_distance(p)) * smoothstep(-0.25, 0.35, sin(p.x * 0.31 + sin(p.y * 0.17) * 1.7) + sin(p.y * 0.27 + p.x * 0.09))
	pueblo *= 1.0 - 0.9 * verde
	var canada := 0.0
	if p.y < -430.0 and p.x > -352.0:
		canada = (1.0 - smoothstep(105.0, 160.0, Ensanche._canada(p))) * smoothstep(24.0, 40.0, s) * (1.0 - Ensanche.playa(p))
	return maxf(maxf(pueblo, canada), Panoramica.patio(p))


func _mask_at(col: int, row: int) -> Color:
	var c0 := col / 2
	var r0 := row / 2
	var c1 := mini(c0 + (col % 2), _mask_count.x - 1)
	var r1 := mini(r0 + (row % 2), _mask_count.y - 1)
	var w := _mask_count.x
	return (_masks[r0 * w + c0] + _masks[r0 * w + c1] + _masks[r1 * w + c0] + _masks[r1 * w + c1]) * 0.25


# --- Colisión y malla ---------------------------------------------------------------------

func _collision() -> void:
	var heights := Ensanche.heights()
	var count := Ensanche.cache_count()
	var cell := Ensanche.CACHE_CELL
	var origin := Ensanche.BOUNDS.position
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
	var body := StaticBody3D.new()
	body.name = "EnsancheSolido"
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
	m.set_shader_parameter("sea_level", Ensanche.SEA_Y)
	m.set_shader_parameter("road_map", _road_texture)
	m.set_shader_parameter("road_rect", Vector4(Ensanche.BOUNDS.position.x, Ensanche.BOUNDS.position.y, _road_texture.get_width(), _road_texture.get_height()))
	return m


func _terrain() -> void:
	var count := Ensanche.cache_count()
	var material := _material()
	var lejanos: Array[MeshInstance3D] = []
	for row in range(0, count.y - 1, SECTOR):
		for col in range(0, count.x - 1, SECTOR):
			var cells := Vector2i(mini(SECTOR, count.x - 1 - col), mini(SECTOR, count.y - 1 - row))
			for level in LOD_STEPS.size():
				var mesh := _sector(Vector2i(col, row), cells, LOD_STEPS[level])
				if mesh == null:
					break
				var tile := MeshInstance3D.new()
				tile.name = "Suelo_%d_%d_%d" % [col, row, level]
				tile.mesh = mesh
				tile.material_override = material
				tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				tile.visibility_range_begin = LOD_RANGES[level]
				tile.visibility_range_end = LOD_RANGES[level + 1]
				add_child(tile)
				if level == LOD_STEPS.size() - 1:
					lejanos.append(tile)
	JuntaLejos.suelos(self, lejanos, 400.0, 950.0)


## Un sector con celdas de `step` × 2 m, o null si todo es fondo del mar o ciudad
func _sector(start: Vector2i, cells: Vector2i, step: int) -> ArrayMesh:
	var heights := Ensanche.heights()
	var count := Ensanche.cache_count()
	var cell := Ensanche.CACHE_CELL
	var origin := Ensanche.BOUNDS.position
	var city := Ensanche.MURO + 2.0
	var deep := Ensanche.SEA_Y - 2.5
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
			var i := rz * count.x + cx
			var x := origin.x + cx * cell
			var z := origin.y + rz * cell
			var h := heights[i]
			# Una celda grande que pisa la ciudad toma la altura del suelo de la ciudad
			if x > -city and z > -city:
				h = CityGrid.ground_y(x, z)
			var left := maxi(cx - step, 0)
			var right := mini(cx + step, count.x - 1)
			var up := maxi(rz - step, 0)
			var low := mini(rz + step, count.y - 1)
			# Junto al muro la vecina de adentro no existe: se mide solo hacia afuera
			if z > -city:
				right = mini(right, floori((-Ensanche.MURO - origin.x) / cell))
			if x > -city:
				low = mini(low, floori((-Ensanche.MURO - origin.y) / cell))
			var dx := (heights[rz * count.x + right] - heights[rz * count.x + left]) / (maxi(1, right - left) * cell)
			var dz := (heights[low * count.x + cx] - heights[up * count.x + cx]) / (maxi(1, low - up) * cell)
			vertices.append(Vector3(x, h + CityTerrain.COLLISION_LIFT, z))
			normals.append(Vector3(-dx, 1.0, -dz).normalized())
			colors.append(_mask_at(cx, rz))
			grid.append(h)
	for r in down:
		for c in across:
			var a := r * width + c
			if maxf(maxf(grid[a], grid[a + 1]), maxf(grid[a + width], grid[a + width + 1])) < deep:
				continue
			# La ciudad y su franja ya tienen suelo hasta 2 m afuera del muro
			var near := vertices[a + width + 1]
			var far := vertices[a]
			if (far.x >= -city and far.z >= -city) or (far.x >= -city and near.z > Ensanche.MURO):
				continue
			indices.append_array([a, a + 1, a + width, a + 1, a + width + 1, a + width])
	if indices.is_empty():
		return null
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
		if maxf(vertices[a].x, vertices[b].x) > -city and maxf(vertices[a].z, vertices[b].z) > -city:
			continue
		var a2 := first + j
		var b2 := first + (j + 1) % ring.size()
		indices.append_array([a, b, b2, a, b2, a2, a, b2, b, a, a2, b2])
	triangles += indices.size() / 3
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# --- Tráfico ------------------------------------------------------------------------------

func _trafico() -> void:
	for index in Ensanche.recorridos.size():
		var route := PackedVector3Array()
		for at in Ensanche.recorridos[index]:
			route.append(CityGrid.lift(Vector3(at.x, 0.05, at.y)))
		# Uno en cada mitad del recorrido
		for k in 2:
			var start := route.size() * (k * 3 + 2) / 6
			var previous := route[start - 1]
			var direction := route[start] - previous
			direction.y = 0.0
			direction = direction.normalized()
			var middle := previous.lerp(route[start], 0.5)
			var car := CAR_SCENE.instantiate() as DriveableCar
			car.definition = COCHES[(index + k * 2) % COCHES.size()]
			car.traffic_route = route
			car.route_start_index = start
			car.transform = Transform3D(Basis(Vector3.UP, atan2(-direction.x, -direction.z)), CityGrid.lift(Vector3(middle.x, 0.3, middle.z)))
			get_parent().add_child(car)


## Gente paseando por las dos banquetas de la corona y hasta las casetas del lago
func _paseantes() -> void:
	const ARRIBA := Presa.CORONA + 0.18
	var rutas: Array[PackedVector3Array] = []
	for radio: float in [Presa.RADIO - 12.5, Presa.RADIO + 22.0]:
		var ruta := PackedVector3Array()
		for k in range(0, 33):
			var p := Presa.polar(lerpf(-0.47, 0.47, k / 32.0), radio)
			ruta.append(Vector3(p.x, ARRIBA, p.y))
		for k in range(31, 0, -1):
			ruta.append(ruta[k])
		rutas.append(ruta)
	for k in Presa.PASARELAS.size():
		var ida := PackedVector3Array()
		var desde := Presa.arranque(k)
		var hasta := desde.move_toward(Presa.PASARELAS[k][1], desde.distance_to(Presa.PASARELAS[k][1]) - 16.0)
		for paso in 13:
			var l := desde.lerp(hasta, paso / 12.0)
			var p := Presa.punto(l.x, l.y)
			ida.append(Vector3(p.x, ARRIBA, p.y))
		for paso in range(11, 0, -1):
			ida.append(ida[paso])
		rutas.append(ida)
	var traje := 0
	for paseo: Array in preload("res://scripts/pueblo_valle.gd").paseos() + preload("res://scripts/playa_poniente.gd").paseos() + preload("res://scripts/campo_valle.gd").paseos() + Panoramica.paseos() + preload("res://scripts/seis_lugares.gd").paseos():
		var ruta := PackedVector3Array()
		for p: Vector2 in paseo[0]:
			ruta.append(Vector3(p.x, 0.0, p.y))
		for k: int in paseo[1]:
			var persona := Pedestrian.new()
			persona.route = ruta
			persona.outfit = traje
			persona.start_segment = (k * ruta.size()) / int(paseo[1])
			persona.start_fraction = 0.25 + 0.1 * (k % 4)
			traje += 1
			get_parent().add_child(persona)
	for index in rutas.size():
		var cuantos := 7 if index < 2 else 2
		for k in cuantos:
			var persona := Pedestrian.new()
			persona.route = rutas[index]
			persona.raised_walkway = true
			persona.outfit = traje
			persona.start_segment = (k * rutas[index].size()) / cuantos
			persona.start_fraction = 0.3
			traje += 1
			get_parent().add_child(persona)
