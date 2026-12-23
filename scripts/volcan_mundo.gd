extends Node3D

## Arma el terreno de Isla Brasa (ver scripts/volcan.gd): relieve, colisión y carreteras
## pintadas en el suelo. Al final llama a scripts/brasa.gd, que levanta todo lo construido.
##
## La isla mide cuatro veces Isla Plata, así que el suelo va en sectores de 128 m con tres
## niveles de detalle: celdas de 2 m cerca de la cámara, de 4 m a media distancia y de 8 m
## lejos. Cada sector lleva un faldón vertical en su orilla para tapar la rendija que deja un
## vecino con otro nivel de detalle.

const JuntaLejos := preload("res://scripts/junta_lejos.gd")
const SHADER: Shader = preload("res://shaders/volcan_terreno.gdshader")
const EDIFICIOS := "res://assets/isla/edificios/"
const ARBOLES := "res://assets/isla/arboles/"
## Celdas de 2 m por sector
const SECTOR := 64
## Paso en celdas de cada nivel de detalle y distancia a la que cambia
const LOD_STEPS := [1, 2, 4]
const LOD_RANGES := [0.0, 300.0, 720.0, 0.0]
const SKIRT := 6.0

var _body: StaticBody3D
## Distancia a la calle (cuadrícula de 2 m) y máscaras de suelo (cuadrícula de 4 m)
var _roads := PackedFloat32Array()
var _masks := PackedColorArray()
var _mask_count := Vector2i.ZERO
## Distancia a la calle en una textura de 1 m que el shader lee por pixel: así las orillas y
## las rayas no hacen zigzag entre vértice y vértice
var _road_texture: ImageTexture
const ROAD_TEXEL := 1.0
## Media precisión: con 8 bits las rayas salían en escalera. r = distancia sin signo,
## g = distancia con signo recortada a ±3, solo para la doble raya del centro (si el signo
## llegara lejos, entre una celda de un lado y una vacía saldría una raya fantasma)
const ROAD_FAR := 14.0
## Altura sobre la calzada a la que la roca se junta con el portal del túnel
const LINTEL := 13.0
var triangles := 0
## Alturas que se dibujan: las de la colisión, con el cerro entero encima del túnel
var _seen := PackedFloat32Array()


func build() -> void:
	_body = StaticBody3D.new()
	_body.name = "VolcanSolido"
	add_child(_body)
	_seen = Volcan.heights().duplicate()
	for i: int in Volcan.cover:
		_seen[i] = Volcan.cover[i]
	_paint()
	_collision()
	_roof()
	_terrain()
	var brasa := preload("res://scripts/brasa.gd").new()
	brasa.name = "Brasa"
	add_child(brasa)
	_puente(brasa)
	brasa.build()


## El Puente del Tizón va completo desde la carga: es por donde se llega a la isla
func _puente(brasa: Node3D) -> void:
	preload("res://scripts/brasa_taller.gd").prepare()
	var puente := preload("res://scripts/brasa_puente.gd").new()
	puente.asfalto()
	puente.raise(self, 1500.0, false)
	puente.levantar()
	puente.raise(self, 1500.0)
	var losa := ConcavePolygonShape3D.new()
	losa.backface_collision = true
	losa.set_faces(puente.tablero)
	var collider := CollisionShape3D.new()
	collider.shape = losa
	_body.add_child(collider)
	for item: Array in puente.lamps:
		brasa._lamp(item)
	for item: Array in puente.steam:
		brasa._steam(item)


func _tex(path: String) -> Texture2D:
	return load(path) as Texture2D


# --- Datos por vértice --------------------------------------------------------------------

## Calles y máscaras del suelo, guardadas en disco junto con el relieve
func _paint() -> void:
	const Horneado := preload("res://scripts/horneado.gd")
	const FUENTE := "res://scripts/volcan_mundo.gd"
	var saved := Horneado.leer("suelo_brasa", FUENTE)
	var image: Image
	if saved.size() == 5:
		_roads = saved[0]
		_masks = saved[1]
		_mask_count = saved[2]
		var size: Vector2i = saved[3]
		image = Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGH, saved[4])
	else:
		_paint_roads()
		_paint_masks()
		image = _paint_road_texture()
		Horneado.guardar("suelo_brasa", [_roads, _masks, _mask_count, image.get_size(), image.get_data()], FUENTE)
	_road_texture = ImageTexture.create_from_image(image)


## Distancia a la calle en "metros de avenida", como StreetPlan.street_distance, pero
## estampada tramo por tramo: mucho más rápido que preguntar celda por celda.
func _paint_roads() -> void:
	var count := Volcan.cache_count()
	var origin := Volcan.BOUNDS.position
	var cell := Volcan.CACHE_CELL
	_roads.resize(count.x * count.y)
	_roads.fill(16.0)
	for index in StreetPlan.segments.size():
		var edge := StreetPlan.segments[index]
		var a := Vector2(edge.x, edge.y)
		var b := Vector2(edge.z, edge.w)
		var half := StreetPlan.half_widths[index]
		var reach := half + 16.0
		var lo := ((Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2.ONE * reach - origin) / cell).floor()
		var hi := ((Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2.ONE * reach - origin) / cell).ceil()
		if hi.x < 0 or hi.y < 0 or lo.x >= count.x or lo.y >= count.y:
			continue
		for row in range(maxi(0, int(lo.y)), mini(count.y, int(hi.y) + 1)):
			for col in range(maxi(0, int(lo.x)), mini(count.x, int(hi.x) + 1)):
				var p := origin + Vector2(col, row) * cell
				if _buried(index, p):
					continue
				var real := Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p)
				var d := real * StreetPlan.AVENIDA / half if real <= half else StreetPlan.AVENIDA + real - half
				var i := row * count.x + col
				if d < _roads[i]:
					_roads[i] = d


## La calle del túnel no se pinta en el cerro que tiene encima, ni la del puente en el fondo del mar
func _buried(index: int, p: Vector2) -> bool:
	if StreetPlan.flags[index] & StreetPlan.DECK:
		return true
	return StreetPlan.flags[index] & StreetPlan.TUNEL and Volcan.tunnel_at(p).x > Volcan.tunnel_mouths.x - 1.0 and Volcan.tunnel_at(p).x < Volcan.tunnel_mouths.y + 1.0


func _paint_road_texture() -> Image:
	var origin := Volcan.BOUNDS.position
	var size := Vector2i((Volcan.BOUNDS.size / ROAD_TEXEL).ceil()) + Vector2i.ONE
	var pairs := PackedFloat32Array()
	pairs.resize(size.x * size.y * 2)
	for i in size.x * size.y:
		pairs[i * 2] = ROAD_FAR
		pairs[i * 2 + 1] = 3.0
	var best := PackedFloat32Array()
	best.resize(size.x * size.y)
	best.fill(ROAD_FAR)
	for index in StreetPlan.segments.size():
		var edge := StreetPlan.segments[index]
		var a := Vector2(edge.x, edge.y)
		var b := Vector2(edge.z, edge.w)
		var half := StreetPlan.half_widths[index]
		var reach := half + 6.0
		var lo := ((Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2.ONE * reach - origin) / ROAD_TEXEL).floor()
		var hi := ((Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2.ONE * reach - origin) / ROAD_TEXEL).ceil()
		if hi.x < 0 or hi.y < 0 or lo.x >= size.x or lo.y >= size.y:
			continue
		for row in range(maxi(0, int(lo.y)), mini(size.y, int(hi.y) + 1)):
			for col in range(maxi(0, int(lo.x)), mini(size.x, int(hi.x) + 1)):
				var p := origin + Vector2(col, row) * ROAD_TEXEL
				if _buried(index, p):
					continue
				var real := Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p)
				var d := real * StreetPlan.AVENIDA / half if real <= half else StreetPlan.AVENIDA + real - half
				var i := row * size.x + col
				if d < best[i]:
					best[i] = d
					pairs[i * 2] = d
					# En la bifurcación del túnel se enciman tres calles: ahí no se pinta raya central
					pairs[i * 2 + 1] = 3.0 if (index >= Volcan.pista_tramos.x and index < Volcan.pista_tramos.y) or p.distance_squared_to(Volcan.climb[-1]) < 1000.0 else clampf(d if (b - a).cross(p - a) >= 0.0 else -d, -3.0, 3.0)
	var image := Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGF, pairs.to_byte_array())
	image.convert(Image.FORMAT_RGH)
	return image


## r = colada de lava, g = cafetal, b = explanada de Los Hervideros, a = playa de arena negra
func _paint_masks() -> void:
	var count := Volcan.cache_count()
	_mask_count = Vector2i((count.x - 1) / 2 + 1, (count.y - 1) / 2 + 1)
	_masks.resize(_mask_count.x * _mask_count.y)
	var origin := Volcan.BOUNDS.position
	var cell := Volcan.CACHE_CELL * 2.0
	for row in _mask_count.y:
		for col in _mask_count.x:
			var p := origin + Vector2(col, row) * cell
			var mask := Color(0, 0, 0, 0)
			var s := Volcan.shore(p)
			if s > -40.0:
				mask.r = maxf(Volcan.lava(p), Volcan.vieja(p) * 0.66)
				# Tizón Viejo quedó entero bajo la colada
				if Volcan.sites.has("viejo"):
					mask.r = maxf(mask.r, 1.0 - smoothstep(20.0, 33.0, p.distance_to(Volcan.sites["viejo"][0])))
				mask.g = Volcan.coffee(p, Volcan.cone(p, false))
				if Volcan.pad_center != Vector2.INF:
					mask.b = 1.0 - smoothstep(-2.0, 6.0, Volcan._pad_gap(p))
				mask.a = maxf(Volcan.arena_coast((p - Volcan.CENTER).angle()), Volcan._lobe((p - Volcan.CENTER).angle(), deg_to_rad(129.0), 0.17))
				# El patio del beneficio es de grava, sin surcos de cafetal
				if Volcan.sites.has("beneficio"):
					var yard: Array = Volcan.sites["beneficio"]
					var q := (p - (yard[0] as Vector2)).rotated(-float(yard[2])).abs() - (yard[1] as Vector2)
					var apron := 1.0 - smoothstep(-1.0, 7.0, maxf(q.x, q.y))
					mask.b = maxf(mask.b, apron)
					mask.g *= 1.0 - apron
			# Terraplenes del puente: bloques de basalto, como el malpaís
			if absf(p.x - Volcan.CAUSE_X) < 48.0 and p.y < Volcan.CENTER.y - Volcan.shore_radius(-1.45) + 20.0:
				mask.r = 1.0
			_masks[row * _mask_count.x + col] = mask


func _mask_at(col: int, row: int) -> Color:
	# Vértice de la cuadrícula de 2 m: promedio de las celdas de 4 m que lo rodean
	var c0 := col / 2
	var r0 := row / 2
	var c1 := mini(c0 + (col % 2), _mask_count.x - 1)
	var r1 := mini(r0 + (row % 2), _mask_count.y - 1)
	var w := _mask_count.x
	return (_masks[r0 * w + c0] + _masks[r0 * w + c1] + _masks[r1 * w + c0] + _masks[r1 * w + c1]) * 0.25


# --- Colisión y malla ---------------------------------------------------------------------

func _collision() -> void:
	var heights := Volcan.heights()
	var count := Volcan.cache_count()
	var cell := Volcan.CACHE_CELL
	var origin := Volcan.BOUNDS.position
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


## Colisión del cerro sobre el túnel, para quien camine o aterrice arriba
func _roof() -> void:
	if Volcan.cover.is_empty():
		return
	var count := Volcan.cache_count()
	var cell := Volcan.CACHE_CELL
	var origin := Volcan.BOUNDS.position
	var at := func(i: int) -> Vector3:
		return Vector3(origin.x + (i % count.x) * cell, _seen[i] + CityTerrain.COLLISION_LIFT, origin.y + (i / count.x) * cell)
	var faces := PackedVector3Array()
	var done := {}
	for i: int in Volcan.cover:
		# Las cuatro celdas que tocan el vértice, para que la tapa alcance la ladera de los lados
		for a: int in [i, i - 1, i - count.x, i - count.x - 1]:
			if done.has(a) or _mouth(a, count.x):
				continue
			done[a] = true
			var p: Vector3 = at.call(a)
			var q: Vector3 = at.call(a + 1)
			var r: Vector3 = at.call(a + count.x)
			var s: Vector3 = at.call(a + count.x + 1)
			faces.append_array([p, q, r, q, s, r])
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	_body.add_child(collider)


## Celda de 2 m que quedaría como una cortina tapando una boca del túnel
func _mouth(i: int, width: int, step := 1) -> bool:
	var covered := 0
	var open := 0
	for k: int in [i, i + step, i + width * step, i + (width + 1) * step]:
		if Volcan.cover.has(k):
			covered += 1
			continue
		var p := Volcan.BOUNDS.position + Vector2(k % width, k / width) * Volcan.CACHE_CELL
		var at := Volcan.tunnel_at(p)
		if absf(at.y) <= Volcan.TUNEL_HALF and (at.x <= Volcan.tunnel_mouths.x or at.x >= Volcan.tunnel_mouths.y):
			open += 1
	return covered > 0 and open > 0


## La pared del cráter arriba de la boca. La celda omitida por `_mouth` dejaba un hoyo desde el
## portal hasta el cerro: aquí se cierra, con los vértices de afuera subidos al borde del portal.
func _lintel(corners: Array, ids: Array[int], vertices: PackedVector3Array, normals: PackedVector3Array,
		uv2: PackedVector2Array, colors: PackedColorArray, indices: PackedInt32Array) -> void:
	var p := Volcan.BOUNDS.position + Vector2(ids[0] % Volcan.cache_count().x, ids[0] / Volcan.cache_count().x) * Volcan.CACHE_CELL
	var along := Volcan.tunnel_at(p).x
	var level := Volcan.tunnel_level(clampf(along, Volcan.tunnel_mouths.x, Volcan.tunnel_mouths.y))
	var top := -INF
	for i in ids:
		if Volcan.cover.has(i):
			top = maxf(top, float(Volcan.cover[i]))
	if top < level + LINTEL + 1.5:
		return
	var out := Volcan.tunnel_dir * (1.0 if along > Volcan.tunnel_len * 0.5 else -1.0)
	var first := vertices.size()
	for k in 4:
		var v := vertices[corners[k]]
		v.y = maxf(v.y, level + LINTEL)
		vertices.append(v)
		normals.append(Vector3(out.x, 0.15, out.y).normalized())
		uv2.append(Vector2(16.0, 0.0))
		colors.append(colors[corners[k]])
	indices.append_array([first, first + 1, first + 2, first + 1, first + 3, first + 2])


func _material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("asphalt", _tex(EDIFICIOS + "T_Concrete_Asphalt_BaseColor.png"))
	m.set_shader_parameter("concrete", _tex(EDIFICIOS + "T_Concrete_BaseColor.png"))
	m.set_shader_parameter("grass", _tex("res://assets/city/coast/grass_ground_diff_1k.jpg"))
	m.set_shader_parameter("grass_relief", _tex("res://assets/city/coast/grass_ground_nor_gl_1k.jpg"))
	m.set_shader_parameter("sand", _tex("res://assets/city/coast/sandy_gravel_diff_1k.jpg"))
	m.set_shader_parameter("rock", _tex(ARBOLES + "Rocks_Diffuse.png"))
	for suelo: String in ["picon", "escoria", "pedregal", "corte"]:
		m.set_shader_parameter(suelo, _tex("res://assets/isla_brasa/superficies/%s_diff.jpg" % suelo))
	m.set_shader_parameter("sea_level", Volcan.SEA_Y)
	m.set_shader_parameter("vent", Volcan.VENT)
	m.set_shader_parameter("caldera", Vector3(Volcan.RIM_R - Volcan.RIM_FLAT, Volcan.FLOOR_R, Volcan.caldera_y()))
	m.set_shader_parameter("paving", _tex("res://assets/isla_brasa/superficies/adoquin_diff.jpg"))
	m.set_shader_parameter("cinder", Vector3(Volcan.CINDER.x, Volcan.CINDER.y, Volcan.CINDER_R))
	m.set_shader_parameter("road_map", _road_texture)
	var texels := Vector2(_road_texture.get_width(), _road_texture.get_height())
	m.set_shader_parameter("road_rect", Vector4(Volcan.BOUNDS.position.x, Volcan.BOUNDS.position.y, texels.x * ROAD_TEXEL, texels.y * ROAD_TEXEL))
	return m


func _terrain() -> void:
	var count := Volcan.cache_count()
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


## Un sector con celdas de `step` × 2 m. Devuelve null si todo queda en el fondo del mar o
## dentro de la ciudad.
func _sector(start: Vector2i, cells: Vector2i, step: int) -> ArrayMesh:
	var heights := _seen
	var count := Volcan.cache_count()
	var cell := Volcan.CACHE_CELL
	var origin := Volcan.BOUNDS.position
	var city := CityGrid.border() + 2.0
	var deep := Volcan.SEA_Y - 2.5
	var across := ceili(float(cells.x) / step)
	var down := ceili(float(cells.y) / step)
	var width := across + 1
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv2 := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var grid := []
	for r in down + 1:
		var rz := mini(start.y + r * step, start.y + cells.y)
		for c in width:
			var cx := mini(start.x + c * step, start.x + cells.x)
			var i := rz * count.x + cx
			var x := origin.x + cx * cell
			var z := origin.y + rz * cell
			var left := maxi(cx - step, 0)
			var right := mini(cx + step, count.x - 1)
			var up := maxi(rz - step, 0)
			var low := mini(rz + step, count.y - 1)
			var dx := (heights[rz * count.x + right] - heights[rz * count.x + left]) / ((right - left) * cell)
			var dz := (heights[low * count.x + cx] - heights[up * count.x + cx]) / ((low - up) * cell)
			vertices.append(Vector3(x, heights[i] + CityTerrain.COLLISION_LIFT, z))
			normals.append(Vector3(-dx, 1.0, -dz).normalized())
			uv2.append(Vector2(_roads[i], 0.0))
			colors.append(_mask_at(cx, rz))
			grid.append(heights[i])
	for r in down:
		for c in across:
			var a := r * width + c
			var corners := [a, a + 1, a + width, a + width + 1]
			var under := true
			for k: int in corners:
				if float(grid[k]) >= deep:
					under = false
			if under:
				continue
			var mid := Vector2(vertices[a].x + vertices[a + width + 1].x, vertices[a].z + vertices[a + width + 1].z) * 0.5
			if absf(mid.x) < city and mid.y < city:
				continue
			if step == 1 and not Volcan.cover.is_empty() and _mouth((start.y + r) * count.x + start.x + c, count.x):
				var first_cell := (start.y + r) * count.x + start.x + c
				var ids: Array[int] = [first_cell, first_cell + 1, first_cell + count.x, first_cell + count.x + 1]
				_lintel(corners, ids, vertices, normals, uv2, colors, indices)
				continue
			indices.append_array([a, a + 1, a + width, a + 1, a + width + 1, a + width])
	if indices.is_empty():
		return null
	# Faldón: copia del contorno hundida SKIRT metros, unida al borde del sector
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
		uv2.append(uv2[k])
		colors.append(colors[k])
	for j in ring.size():
		var a: int = ring[j]
		var b: int = ring[(j + 1) % ring.size()]
		if float(grid[a]) < deep and float(grid[b]) < deep:
			continue
		var a2 := first + j
		var b2 := first + (j + 1) % ring.size()
		indices.append_array([a, b, b2, a, b2, a2, a, b2, b, a, a2, b2])
	triangles += indices.size() / 3
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


# --- Revisión -----------------------------------------------------------------------------

func _on_ground(p: Vector2) -> Vector3:
	return Vector3(p.x, CityGrid.ground_y(p.x, p.y), p.y)


## Cámara detrás del coche (3.6 m arriba) mirando 26 m adelante por la carretera
func _chase(line: PackedVector2Array, i: int, title: String) -> Array:
	var from := line[i]
	var ahead := line[mini(i + 1, line.size() - 1)]
	var dir := (ahead - from).normalized()
	var eye := from - dir * 12.0
	var target := from + dir * 26.0
	return [title, _on_ground(eye) + Vector3(0, 3.6, 0), _on_ground(target) + Vector3(0, 1.2, 0)]


## Vistas para revisar la isla con _perf/isla_shots.tscn -- --set=volcan_...
func views(set_name: String) -> Array:
	var v := Volcan.VENT
	match set_name:
		"volcan_aereo":
			return [
				["aereo_noroeste", Vector3(-560, 380, 640), Vector3(v.x, 60, v.y)],
				["aereo_sureste", Vector3(980, 300, 1960), Vector3(v.x, 60, v.y)],
				["aereo_ciudad", Vector3(260, 160, 300), Vector3(260, 20, 1100)],
				["planta", Vector3(Volcan.CENTER.x, 1700, Volcan.CENTER.y + 1), Vector3(Volcan.CENTER.x, 0, Volcan.CENTER.y)],
			]
		"volcan_juego":
			var list := []
			var c := Volcan.causeway
			list.append(_chase(c, 1, "calzada_salida"))
			list.append(_chase(c, 2, "calzada_mar"))
			for i in [3, 20, 40, 60, 80, 100]:
				if i < Volcan.ring.size() - 1:
					list.append(_chase(Volcan.ring, i, "costa_%d" % i))
			for i in [4, 15, 30, 45, 60, 75, Volcan.climb.size() - 3]:
				if i < Volcan.climb.size() - 1:
					list.append(_chase(Volcan.climb, i, "subida_%d" % i))
			for i in [3, 10, 16]:
				if i < Volcan.coffee_road.size() - 1:
					list.append(_chase(Volcan.coffee_road, i, "cafetal_%d" % i))
			list.append(_chase(Volcan.crater_ring, 6, "crater_anillo"))
			list.append(["crater_arriba", Vector3(v.x - 40, Volcan.RIM_H + 160, v.y + 60), Vector3(v.x, Volcan.FLOOR_H, v.y)])
			list.append(["crater_dentro", _on_ground(Volcan.crater_ring[12]) + Vector3(0, 3.0, 0), Vector3(v.x, Volcan.FLOOR_H, v.y)])
			if Volcan.pad_center != Vector2.INF:
				list.append(["hervideros", _on_ground(Volcan.pad_road[0]) + Vector3(0, 3.6, 0), _on_ground(Volcan.pad_center) + Vector3(0, 2, 0)])
			return list
		"volcan_subida":
			# El Camino al Cráter: sus parajes desde el coche y de frente, y el filo
			var list := []
			for i in [19, 24, 34, 40, 48, 54, 64, 70, 79, 83, 90, 95, 99]:
				if i < Volcan.climb.size() - 1:
					list.append(_chase(Volcan.climb, i, "sube_%d" % i))
			for paraje: String in Volcan.parajes_subida:
				var site := Volcan.site_frame(paraje)
				var half: Vector2 = Volcan.sites[paraje][1]
				list.append(["paraje_" + paraje, site * Vector3(-half.x - 13.0, 5.5, -9.0), site * Vector3(2.0, 2.4, 1.5)])
				list.append(["alto_" + paraje, site * Vector3(-half.x - 16.0, 26.0, 26.0), site * Vector3(3.0, 0.0, 0.0)])
			for i in [6, 14, 22, 30, 38, 44]:
				var at := _on_ground(Volcan.crater_ring[i]) + Vector3(0, 3.4, 0)
				list.append(["filo_%d" % i, at, Vector3(v.x, Volcan.FLOOR_H + 30.0, v.y)])
			for deg: float in [62.0, 118.0, -75.0]:
				var p := Volcan.caldera(deg, Volcan.RIM_R - 6.0)
				list.append(["mirador_%d" % roundi(deg), _on_ground(p) + Vector3(0, 2.0, 0), Vector3(v.x, Volcan.FLOOR_H + 20.0, v.y)])
			return list
		"volcan_viento":
			var q := func(x: float, z: float, y: float) -> Vector3: return Vector3(x, CityGrid.ground_y(x, z) + y, z)
			var primera: Vector2 = preload("res://scripts/brasa_sur.gd").aerogeneradores()[1]
			return [
				["viento_aire", Vector3(1130, 120, 1420), Vector3(760, 10, 1290)],
				["viento_tierra", Vector3(840, 62, 1190), q.call(680, 1330, 14.0)],
				["viento_costera", _on_ground(Volcan.ring[37]) + Vector3(0, 3.4, 0), q.call(760, 1330, 18.0)],
				["viento_calle", _on_ground(Volcan.parque_calle[8]) + Vector3(0, 3.2, 0), _on_ground(Volcan.parque_calle[18]) + Vector3(0, 9.0, 0)],
				["viento_mar", q.call(830, 1300, 3.0), Vector3(960, 26, 1230)],
				["viento_entrada", q.call(700, 1327, 3.4), q.call(652, 1319, 5.0)],
				["viento_pie", q.call(primera.x + 22.0, primera.y + 16.0, 2.0), q.call(primera.x, primera.y, 38.0)],
				["viento_cerca", q.call(primera.x + 34.0, primera.y + 14.0, 58.0), q.call(primera.x, primera.y, 60.0)],
				["viento_ladera", q.call(566, 1250, 22.0), Vector3(800, 20, 1330)],
				["viento_punta", Vector3(850, 40, 1450), Vector3(990, 6, 1280)],
				["viento_camino", _on_ground(Volcan.punta_calle[10]) + Vector3(0, 3.2, 0), _on_ground(Volcan.punta_calle[20]) + Vector3(0, 8.0, 0)],
				["viento_cabo", Vector3(1120, 26, 1130), Vector3(960, 14, 1330)],
				["viento_arriba", Vector3(960, 520, 1290), Vector3(900, 0, 1289)],
			]
		"volcan_sur":
			var r := func(deg: float, rr: float, y: float) -> Vector3: return _on_ground(Volcan.rumbo(deg, rr)) + Vector3(0, y, 0)
			var list := [
				["sur_pueblo_mar", Vector3(Volcan.rumbo(131.0, 760.0).x, 34, Volcan.rumbo(131.0, 760.0).y), r.call(125.0, 480.0, 6.0)],
				["sur_pueblo_alto", r.call(114.0, 400.0, 26.0), r.call(130.0, 560.0, 4.0)],
				["sur_plaza", r.call(131.2, 597.0, 2.6), r.call(128.0, 520.0, 14.0)],
				["sur_malecon", _on_ground(Volcan.caleta_baja[8]) + Vector3(0, 3.2, 0), _on_ground(Volcan.caleta_baja[18]) + Vector3(0, 2.4, 0)],
				["sur_calle_alta", _on_ground(Volcan.caleta_alta[6]) + Vector3(0, 3.2, 0), _on_ground(Volcan.caleta_alta[14]) + Vector3(0, 2.4, 0)],
				["sur_costera", _on_ground(Volcan.ring[117]) + Vector3(0, 3.4, 0), _on_ground(Volcan.ring[121]) + Vector3(0, 2.4, 0)],
				["sur_escalinata", r.call(126.4, 540.0, 1.8), r.call(126.4, 480.0, 5.0)],
				["sur_templo", r.call(121.5, 474.0, 5.0), r.call(120.6, 444.0, 8.0)],
				["sur_muelle", Vector3(Volcan.rumbo(131.8, 640.0).x, 6.6, Volcan.rumbo(131.8, 640.0).y), Vector3(Volcan.rumbo(131.8, 724.0).x, 6.0, Volcan.rumbo(131.8, 724.0).y)],
				["sur_zigzag", r.call(127.0, 640.0, 70.0), r.call(126.0, 370.0, 0.0)],
				["sur_zigzag_coche", _on_ground(Volcan.camino_sur[40]) + Vector3(0, 3.4, 0), _on_ground(Volcan.camino_sur[46]) + Vector3(0, 2.0, 0)],
				["sur_rio_aire", r.call(139.0, 560.0, 60.0), r.call(148.0, 640.0, 0.0)],
				["sur_rio_puente", _on_ground(Volcan.ring[132]) + Vector3(0, 3.4, 0), _on_ground(Volcan.ring[136]) + Vector3(0, 1.4, 0)],
				["sur_rio_boca", Vector3(Volcan.rumbo(143.0, 800.0).x, 22, Volcan.rumbo(143.0, 800.0).y), r.call(147.0, 700.0, 0.0)],
				["sur_mirador", Volcan.site_frame("mirador_lava") * Vector3(-14, 3.4, -4), Volcan.site_frame("mirador_lava") * Vector3(14, 1.0, 1)],
				["sur_pista_aire", r.call(49.0, 700.0, 70.0), r.call(50.0, 580.0, 0.0)],
				["sur_pista_recta", _on_ground(Volcan.pista[2]) + Vector3(0, 3.2, 0), _on_ground(Volcan.pista[9]) + Vector3(0, 2.6, 0)],
				["sur_pista_curva", _on_ground(Volcan.pista[24]) + Vector3(0, 3.2, 0), _on_ground(Volcan.pista[29]) + Vector3(0, 1.6, 0)],
				["sur_tubo_boca", _on_ground(Volcan.tubo[3]) + Vector3(0, 3.4, 0), _on_ground(Volcan.tubo[7]) + Vector3(0, 4.0, 0)],
				["sur_tubo_dentro", _on_ground(Volcan.tubo[13]) + Vector3(0, 3.0, 0), _on_ground(Volcan.tubo[18]) + Vector3(0, 3.0, 0)],
				["sur_tubo_aire", r.call(12.0, 560.0, 50.0), r.call(20.5, 520.0, 0.0)],
				["sur_base", Volcan.site_frame("base") * Vector3(-66, 30, -44), Volcan.site_frame("base") * Vector3(6, 0, 4)],
				["sur_base_pie", Volcan.site_frame("base") * Vector3(10, 2.0, -12), Volcan.site_frame("base") * Vector3(34, 4.0, 8)],
				["sur_base_bunker", Volcan.site_frame("base") * Vector3(-44, 2.0, 5), Volcan.site_frame("base") * Vector3(-47, 1.4, 16)],
				["sur_panteon", Volcan.site_frame("panteon") * Vector3(-3, 5.0, -18), Volcan.site_frame("panteon") * Vector3(0, 0.6, 3)],
				["sur_pozas", Volcan.site_frame("pozas") * Vector3(-6, 7.0, -20), Volcan.site_frame("pozas") * Vector3(0, 0.6, 2)],
				["sur_surf", Volcan.site_frame("surf") * Vector3(13, 4.0, 14), Volcan.site_frame("surf") * Vector3(-3, 0.6, -1)],
				["sur_milpa", Volcan.site_frame("milpa") * Vector3(-20, 7.0, 26), Volcan.site_frame("milpa") * Vector3(4, 0.6, -2)],
				["sur_encallado", r.call(105.0, 505.0, 6.0), Vector3(Volcan.rumbo(101.0, 527.0).x, 3, Volcan.rumbo(101.0, 527.0).y)],
				["sur_fortin", r.call(97.0, 452.0, 5.0), r.call(94.0, 414.0, 4.0)],
			]
			return list
		"volcan_dentro":
			# La Caldera a pie, desde el coche y desde el filo
			var at := func(deg: float, r: float, y: float) -> Vector3: return _on_ground(Volcan.caldera(deg, r)) + Vector3(0, y, 0)
			return [
				["dentro_tunel", at.call(0.0, 150.0, 3.4), at.call(0.0, 0.0, 24.0)],
				["dentro_avenida", at.call(2.0, 104.0, 2.2), at.call(0.0, 0.0, 26.0)],
				["dentro_plaza", at.call(-8.0, 56.0, 1.8), at.call(170.0, 20.0, 18.0)],
				["dentro_ronda_a", at.call(24.0, 112.0, 3.4), at.call(44.0, 113.0, 5.0)],
				["dentro_ronda_b", at.call(86.0, 112.0, 3.4), at.call(106.0, 113.0, 6.0)],
				["dentro_ronda_c", at.call(-62.0, 112.0, 3.4), at.call(-84.0, 114.0, 8.0)],
				["dentro_fragua", at.call(172.0, 100.0, 4.0), at.call(180.0, 124.0, 12.0)],
				["dentro_caida", at.call(151.0, 119.0, 3.0), at.call(163.0, 150.0, 16.0)],
				["dentro_calle", at.call(100.0, 86.0, 1.8), at.call(124.0, 86.0, 5.0)],
				["dentro_calle_b", at.call(-150.0, 86.0, 1.8), at.call(-128.0, 86.0, 5.0)],
				["dentro_mercado", at.call(33.0, 54.0, 1.8), at.call(45.0, 76.0, 4.0)],
				["dentro_teatro", at.call(121.0, 46.0, 7.0), at.call(124.0, 70.0, 1.0)],
				["dentro_museo", at.call(-24.0, 52.0, 1.8), at.call(-36.0, 66.0, 5.0)],
				["dentro_cafe", at.call(-100.0, 50.0, 1.8), at.call(-112.0, 64.0, 2.0)],
				["dentro_filo", at.call(20.0, 190.0, 5.0), at.call(200.0, 40.0, 14.0)],
				["dentro_filo_b", at.call(-118.0, 190.0, 5.0), at.call(60.0, 40.0, 14.0)],
				["dentro_arriba", at.call(-60.0, 120.0, 150.0), at.call(120.0, 20.0, 0.0)],
				["dentro_planta", Vector3(v.x, Volcan.FLOOR_H + 290.0, v.y), Vector3(v.x + 1.0, Volcan.FLOOR_H, v.y)],
			]
		"volcan_union":
			return views("volcan_revision").filter(func(v: Array) -> bool: return String(v[0]) in ["llegada_playa", "pie_explanada", "pie_cerrito", "pie_punta_lava", "union_desde_calzada"])
		"volcan_revision":
			# Recorrido largo para buscar defectos: carreteras cada tanto, a pie fuera de ellas,
			# la unión con la ciudad y vistas hacia abajo para ver costuras entre niveles de detalle
			var list := []
			var b := CityGrid.border()
			list.append(["union_muro", Vector3(Volcan.CAUSE_X - 30, 6, b - 30), _on_ground(Vector2(Volcan.CAUSE_X, b + 30))])
			list.append(["union_desde_calzada", _on_ground(Vector2(Volcan.CAUSE_X + 3, b + 60)) + Vector3(0, 3.6, 0), _on_ground(Vector2(Volcan.CAUSE_X, b - 20)) + Vector3(0, 1.5, 0)])
			list.append(["union_lado", Vector3(Volcan.CAUSE_X + 60, 8, b + 20), _on_ground(Vector2(Volcan.CAUSE_X, b + 10))])
			var landing := Volcan.causeway[3]
			list.append(["llegada_playa", _on_ground(landing + Vector2(-60, 20)) + Vector3(0, 1.7, 0), _on_ground(landing) + Vector3(0, 1.0, 0)])
			for i in range(6, Volcan.ring.size() - 1, 20):
				list.append(_chase(Volcan.ring, i, "costa_r%d" % i))
			for i in range(8, Volcan.climb.size() - 1, 22):
				list.append(_chase(Volcan.climb, i, "subida_r%d" % i))
			for i in range(5, Volcan.coffee_road.size() - 1, 12):
				list.append(_chase(Volcan.coffee_road, i, "cafetal_r%d" % i))
			# A pie: malpaís, bancales, playa, cerrito, explanada
			var spots := {
				"pie_malpais_e": Volcan.VENT + Vector2.from_angle(deg_to_rad(26.0)) * 470.0,
				"pie_malpais_o": Volcan.VENT + Vector2.from_angle(deg_to_rad(148.0)) * 520.0,
				"pie_bancales": Volcan.VENT + Vector2.from_angle(deg_to_rad(215.0)) * 330.0,
				"pie_cerrito": Volcan.CINDER + Vector2(-70, -40),
				"pie_explanada": Volcan.pad_center,
				"pie_playa_sur": Volcan.CENTER + Vector2.from_angle(1.78) * (Volcan.shore_radius(1.78) - 25.0),
				"pie_punta_lava": Volcan.CENTER + Vector2.from_angle(0.45) * (Volcan.shore_radius(0.45) - 30.0),
			}
			for title: String in spots:
				var p: Vector2 = spots[title]
				var look := p + (Volcan.VENT - p).normalized().rotated(0.9) * 60.0
				list.append([title, _on_ground(p) + Vector3(0, 1.7, 0), _on_ground(look) + Vector3(0, 1.5, 0)])
			# Hacia abajo desde la ladera y el filo: ahí se notaría una rendija entre sectores
			list.append(["abajo_filo", _on_ground(Volcan.VENT + Vector2(0, -Volcan.RIM_R)) + Vector3(0, 4, 0), _on_ground(Volcan.VENT + Vector2(60, -420))])
			list.append(["abajo_ladera", _on_ground(Volcan.VENT + Vector2(-260, 60)) + Vector3(0, 30, 0), _on_ground(Volcan.VENT + Vector2(-520, 260))])
			list.append(["abajo_este", _on_ground(Volcan.VENT + Vector2(200, 0)) + Vector3(0, 20, 0), _on_ground(Volcan.VENT + Vector2(560, 120))])
			list.append(["union_arriba", Vector3(Volcan.CAUSE_X + 1, 90, b + 40), Vector3(Volcan.CAUSE_X, 0, b + 41)])
			list.append(["llegada_arriba", Vector3(Volcan.CAUSE_X + 1, 110, Volcan.causeway[3].y), Vector3(Volcan.CAUSE_X, 0, Volcan.causeway[3].y + 1)])
			list.append(["vista_desde_ciudad", Vector3(120, 40, 300), Vector3(170, 60, 1200)])
			return list
	return []
