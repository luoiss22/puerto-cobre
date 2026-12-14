extends Node3D

## Al poniente, pasando la barda, la ciudad sigue en un parque grande y plano
## y luego sube a un cerro con un camino en espiral hasta el mirador de la cruz.
## La ciudad se queda plana como el centro de un puerto; el relieve vive aquí.

const DEPTH := 320.0
const HALF_Z := 220.0
const STEP := 2.0
const HILL_U := 215.0
const HILL_H := 30.0
const PLATEAU := 16.0
const FOOT := 100.0
const RIM_H := 34.0
const PARK_U := 110.0
const R0 := 104.0
const R1 := 18.0
const TURNS := 1.35
const ROAD_HALF := 4.0
const FLAT_HALF := 4.8
const BLEND := 10.5
const POND_U := 58.0
const POND_Z := -118.0
const POND_R := Vector2(28.0, 20.0)
const FIELD_U := Vector2(25.0, 95.0)
const FIELD_Z := Vector2(70.0, 115.0)

var border := 0.0
var _cx := 0.0
var _g := GeoBatch.new()
var _rng := RandomNumberGenerator.new()


func build(city_border: float) -> void:
	border = city_border
	_cx = -border - HILL_U
	_rng.seed = 4021
	CityGrid.outer_ground = ground_at
	_terrain()
	_roads()
	_park()
	_g.commit(self, 420.0)
	_hill_details()
	_mirador()
	_letters()
	_g.commit(self, 0.0)
	_backdrop()
	_g.commit(self, 0.0, false)


# ---------------------------------------------------------------- relieve

static func _smooth(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


func _hill(r: float) -> float:
	return HILL_H * (1.0 - smoothstep(PLATEAU, FOOT, r))


func _spiral_theta_total() -> float:
	return TURNS * TAU


## Distancia al eje del camino y la altura del camino en ese punto
func _road_info(x: float, z: float) -> Vector2:
	var best := Vector2(INF, 0.0)
	if x > _cx + R0 - 2.0 and x < -border + 4.0:
		best = Vector2(absf(z), 0.0)
	var dx := x - _cx
	var r := sqrt(dx * dx + z * z)
	if r < R0 + BLEND + 2.0:
		var theta := fposmod(atan2(z, dx), TAU)
		var total := _spiral_theta_total()
		for k in range(3):
			var t := (theta + TAU * float(k)) / total
			if t > 1.0:
				break
			var rr := R0 - (R0 - R1) * t
			var d := absf(r - rr)
			if d < best.x:
				best = Vector2(d, _hill(rr))
	return best


func _pond_q(x: float, z: float) -> float:
	var u := -border - x
	return Vector2((u - POND_U) / POND_R.x, (z - POND_Z) / POND_R.y).length()


func height_at(x: float, z: float) -> float:
	var u := -border - x
	var far := smoothstep(PARK_U, PARK_U + 40.0, u)
	var dx := x - _cx
	var hill := _hill(sqrt(dx * dx + z * z))
	var edge := minf(DEPTH - u, HALF_Z - absf(z))
	var rim := RIM_H * pow(1.0 - smoothstep(0.0, 58.0, edge), 1.4)
	var wave := 2.4 * sin(x * 0.043 + 1.3) * sin(z * 0.051) + 1.1 * sin(x * 0.11 + z * 0.07)
	var natural := maxf(hill, rim) + wave * far
	var q := _pond_q(x, z)
	if q < 1.2:
		natural = lerpf(-0.7, natural, smoothstep(0.82, 1.15, q))
	var road := _road_info(x, z)
	if road.x < BLEND:
		natural = lerpf(road.y, natural, smoothstep(FLAT_HALF, BLEND, road.x))
	return natural


## Tipo de suelo para el agarre de las llantas y los pasos
func ground_at(point: Vector3) -> int:
	if point.x > -border + 0.5:
		return -1
	if _road_info(point.x, point.z).x <= ROAD_HALF + 0.3:
		return CityGrid.Ground.PAVEMENT
	if _on_path(point.x, point.z):
		return CityGrid.Ground.DIRT
	return CityGrid.Ground.GRASS


func _terrain() -> void:
	var cols := int(DEPTH / STEP) + 1
	var rows := int(HALF_Z * 2.0 / STEP) + 1
	var heights := PackedFloat32Array()
	heights.resize(cols * rows)
	for j in rows:
		var z := -HALF_Z + float(j) * STEP
		for i in cols:
			heights[j * cols + i] = height_at(-border - DEPTH + float(i) * STEP, z)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	vertices.resize(cols * rows)
	normals.resize(cols * rows)
	colors.resize(cols * rows)
	var grass_a := Color("5d8243")
	var grass_b := Color("719251")
	var dry := Color("7c8150")
	var dirt := Color("8d775a")
	var shoulder := Color("857258")
	for j in rows:
		for i in cols:
			var k := j * cols + i
			var x := -border - DEPTH + float(i) * STEP
			var z := -HALF_Z + float(j) * STEP
			var h := heights[k]
			var hl := heights[j * cols + maxi(i - 1, 0)]
			var hr := heights[j * cols + mini(i + 1, cols - 1)]
			var hd := heights[maxi(j - 1, 0) * cols + i]
			var hu := heights[mini(j + 1, rows - 1) * cols + i]
			var n := Vector3(hl - hr, STEP * 2.0, hd - hu).normalized()
			vertices[k] = Vector3(x, h, z)
			normals[k] = n
			var noise := 0.5 + 0.5 * sin(x * 0.21 + sin(z * 0.13) * 2.0) * cos(z * 0.17)
			var color := grass_a.lerp(grass_b, noise)
			color = color.lerp(dry, clampf(h / 45.0, 0.0, 0.5))
			color = color.lerp(dirt, smoothstep(0.82, 0.93, 1.0 - n.y))
			var road := _road_info(x, z)
			if road.x < FLAT_HALF + 1.6:
				color = shoulder
			var q := _pond_q(x, z)
			if q < 1.12:
				color = Color("6f6450")
			vertices[k] = Vector3(x, h, z)
			colors[k] = color
	var indices := PackedInt32Array()
	for j in rows - 1:
		for i in cols - 1:
			var a := j * cols + i
			var b := a + 1
			var c := a + cols
			var d := c + 1
			indices.append_array([a, b, d, a, d, c])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	mesh.surface_set_material(0, material)
	var land := MeshInstance3D.new()
	land.mesh = mesh
	land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(land)
	# La colisión usa las mismas alturas; el mapa va a escala 1 y se agranda con el nodo
	var shape := HeightMapShape3D.new()
	shape.map_width = cols
	shape.map_depth = rows
	var scaled := PackedFloat32Array()
	scaled.resize(heights.size())
	for k in heights.size():
		scaled[k] = heights[k] / STEP
	shape.map_data = scaled
	var body := StaticBody3D.new()
	add_child(body)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(-border - DEPTH * 0.5, 0.0, 0.0)
	collider.scale = Vector3.ONE * STEP
	body.add_child(collider)
	# Bardas invisibles donde termina el terreno
	var walls := StaticBody3D.new()
	add_child(walls)
	for item: Array in [
		[Vector3(2.0, 120.0, HALF_Z * 2.0), Vector3(-border - DEPTH + 1.0, 30.0, 0.0)],
		[Vector3(DEPTH, 120.0, 2.0), Vector3(-border - DEPTH * 0.5, 30.0, -HALF_Z + 1.0)],
		[Vector3(DEPTH, 120.0, 2.0), Vector3(-border - DEPTH * 0.5, 30.0, HALF_Z - 1.0)],
	]:
		var wall_shape := BoxShape3D.new()
		wall_shape.size = item[0]
		var wall := CollisionShape3D.new()
		wall.shape = wall_shape
		wall.position = item[1]
		walls.add_child(wall)
	# Agua del lago
	var water := _g.material(Color("3d7f88"), 0.15, 0.1)
	var center := Vector3(-border - POND_U, -0.18, POND_Z)
	_g.cyl(1.0, 1.0, 0.05, Transform3D(Basis.from_scale(Vector3(POND_R.x * 0.97, 1.0, POND_R.y * 0.97)), center), water, 24)


# ---------------------------------------------------------------- caminos

func _spiral_point(t: float) -> Vector3:
	var theta := _spiral_theta_total() * t
	var r := R0 - (R0 - R1) * t
	return Vector3(_cx + r * cos(theta), _hill(r), r * sin(theta))


func _roads() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var asphalt := Color("3c494d")
	var line := Color("e9e3cf")
	var yellow := Color("d8b23a")
	var points: Array[Vector3] = []
	var x := -border + 0.5
	while x > _cx + R0:
		points.append(Vector3(x, 0.0, 0.0))
		x -= 3.0
	var samples := 420
	for k in range(samples + 1):
		points.append(_spiral_point(float(k) / float(samples)))
	_ribbon(st, points, -ROAD_HALF, ROAD_HALF, 0.06, asphalt)
	_ribbon(st, points, -ROAD_HALF + 0.35, -ROAD_HALF + 0.5, 0.075, line)
	_ribbon(st, points, ROAD_HALF - 0.5, ROAD_HALF - 0.35, 0.075, line)
	_ribbon(st, points, -0.12, 0.12, 0.075, yellow, 9)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.9
	var road := MeshInstance3D.new()
	road.mesh = st.commit()
	road.material_override = material
	road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(road)
	# Postes de orilla en el lado del barranco
	var white := _g.material(Color("eeeae0"), 0.8)
	var red := _g.material(Color("c0392b"), 0.6)
	for k in range(14, samples, 7):
		var p := _spiral_point(float(k) / float(samples))
		var out := Vector3(p.x - _cx, 0.0, p.z).normalized()
		var post := p + out * (ROAD_HALF + 0.9)
		_g.box(Vector3(0.18, 0.9, 0.18), Transform3D(Basis.IDENTITY, post + Vector3(0, 0.45, 0)), white)
		_g.box(Vector3(0.19, 0.12, 0.19), Transform3D(Basis.IDENTITY, post + Vector3(0, 0.75, 0)), red)


func _ribbon(st: SurfaceTool, points: Array[Vector3], left: float, right: float, lift: float, color: Color, dash: int = 0) -> void:
	for k in range(points.size() - 1):
		if dash > 0 and (k / dash) % 2 == 1:
			continue
		var a := points[k]
		var b := points[k + 1]
		var ta := (points[mini(k + 1, points.size() - 1)] - points[maxi(k - 1, 0)])
		var tb := (points[mini(k + 2, points.size() - 1)] - points[k])
		var sa := Vector3(-ta.z, 0.0, ta.x).normalized()
		var sb := Vector3(-tb.z, 0.0, tb.x).normalized()
		var up := Vector3(0, lift, 0)
		var a0 := a + sa * left + up
		var a1 := a + sa * right + up
		var b0 := b + sb * left + up
		var b1 := b + sb * right + up
		var n := (b0 - a0).cross(a1 - a0).normalized()
		if n.y < 0.0:
			n = -n
		st.set_color(color)
		st.set_normal(n)
		for v: Vector3 in [a0, b0, a1, a1, b0, b1]:
			st.add_vertex(v)


func _on_path(x: float, z: float) -> bool:
	var u := -border - x
	if u < 12.0 or u > 104.0 or absf(z) > 190.0:
		return false
	return absf(u - 14.0) < 1.6 or absf(u - 102.0) < 1.6 or absf(absf(z) - 188.0) < 1.6 \
		or absf(absf(z) - 45.0) < 1.6


# ---------------------------------------------------------------- parque

func _park() -> void:
	var path := _g.material(Color("c6b08a"), 1.0)
	var curb := _g.material(Color("b3a689"), 0.95)
	var x0 := -border
	# Andadores de tierra apisonada: un circuito grande y tres cruces
	for u in [14.0, 102.0]:
		_g.box(Vector3(3.2, 0.05, 376.0), Transform3D(Basis.IDENTITY, Vector3(x0 - u, 0.025, 0.0)), path)
	for z in [-188.0, 188.0, -45.0, 45.0]:
		_g.box(Vector3(91.2, 0.05, 3.2), Transform3D(Basis.IDENTITY, Vector3(x0 - 58.0, 0.025, z)), path)
	# Portada con el nombre sobre la entrada
	var stone := _g.material(Color("c9b48f"), 0.95)
	for side in [-1.0, 1.0]:
		_g.box(Vector3(1.4, 6.5, 1.4), Transform3D(Basis.IDENTITY, Vector3(x0 - 7.0, 3.25, side * 6.0)), stone, true)
		_g.box(Vector3(1.8, 0.4, 1.8), Transform3D(Basis.IDENTITY, Vector3(x0 - 7.0, 6.7, side * 6.0)), curb)
	_g.box(Vector3(0.8, 1.4, 13.4), Transform3D(Basis.IDENTITY, Vector3(x0 - 7.0, 6.0, 0.0)), _g.material(Color("2f5d68"), 0.8))
	var sign := Label3D.new()
	sign.text = "PARQUE DEL CERRO"
	sign.font_size = 64
	sign.pixel_size = 0.016
	sign.modulate = Color("fff0d4")
	sign.outline_size = 0
	sign.shaded = false
	sign.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	sign.position = Vector3(x0 - 6.55, 6.0, 0.0)
	sign.rotation.y = PI * 0.5
	sign.visibility_range_end = 220.0
	add_child(sign)
	# Bordo del lago y muelle de lanchitas
	var wood := _g.material(Color("7b5a3a"), 0.85)
	for k in range(36):
		var a := TAU * float(k) / 36.0
		var p := Vector3(x0 - POND_U - cos(a) * POND_R.x * 1.02, 0.0, POND_Z + sin(a) * POND_R.y * 1.02)
		_g.box(Vector3(1.0, 0.35, 5.2), Transform3D(Basis(Vector3.UP, a), p + Vector3(0, 0.05, 0)), curb)
	_g.box(Vector3(10.0, 0.25, 2.4), Transform3D(Basis.IDENTITY, Vector3(x0 - POND_U + POND_R.x - 4.0, 0.15, POND_Z)), wood, true)
	var boats := [Color("e2574c"), Color("f2c14e"), Color("4aa3c8")]
	for k in range(3):
		var b := Vector3(x0 - POND_U + 8.0 - float(k) * 7.0, -0.05, POND_Z + 4.0 - float(k) * 3.5)
		_g.box(Vector3(1.6, 0.5, 2.6), Transform3D(Basis(Vector3.UP, float(k) * 0.7), b), _g.material(boats[k], 0.6))
		_g.dome(0.7, 0.6, Transform3D(Basis(Vector3.UP, float(k) * 0.7), b + Vector3(0, 0.25, 0)), _g.material(Color("f4f1e8"), 0.6), 8)
	_cancha()
	_juegos(Vector3(x0 - 30.0, 0.0, -28.0))
	# Árboles: jacarandas, laureles y fresnos lejos de andadores, lago y cancha
	var placed := 0
	var tries := 0
	while placed < 95 and tries < 2000:
		tries += 1
		var u := _rng.randf_range(10.0, 108.0)
		var z := _rng.randf_range(-205.0, 205.0)
		var x := x0 - u
		if absf(z) < 9.0 or _on_path(x, z) or _pond_q(x, z) < 1.35 or _in_field(u, z, 8.0):
			continue
		if u > 20.0 and u < 42.0 and z > -40.0 and z < -14.0:
			continue
		var kind := _rng.randi() % 3
		_tree(Vector3(x, 0.0, z), kind, _rng.randf_range(0.8, 1.25))
		placed += 1
	# Bancas y faroles a lo largo del circuito
	for z in range(-180, 181, 30):
		if absf(z) < 12:
			continue
		for u in [14.0, 102.0]:
			var face := 1.0 if u < 50.0 else -1.0
			_bench(Transform3D(Basis(Vector3.UP, PI * 0.5 * face), Vector3(x0 - u + face * 2.4, 0.0, float(z))))
			_lamp(Vector3(x0 - u - face * 2.2, 0.0, float(z) + 15.0))
	# Bancas a la orilla del lago y junto a la cancha
	for k in range(5):
		var a := PI * 0.15 + float(k) * PI * 0.17
		var spot := Vector3(x0 - POND_U - cos(a) * (POND_R.x + 4.0), 0.0, POND_Z - sin(a) * (POND_R.y + 4.0))
		_bench(Transform3D(Basis(Vector3.UP, PI * 0.5 - a), spot))
	for u in [40.0, 60.0, 80.0]:
		_bench(Transform3D(Basis.IDENTITY, Vector3(x0 - u, 0.0, FIELD_Z.x - 6.0)))


func _in_field(u: float, z: float, margin: float) -> bool:
	return u > FIELD_U.x - margin and u < FIELD_U.y + margin and z > FIELD_Z.x - margin and z < FIELD_Z.y + margin


func _cancha() -> void:
	var lines := _g.material(Color("f2efe6"), 0.8)
	var turf := _g.material(Color("5f9443"), 1.0)
	var x0 := -border
	var cu := (FIELD_U.x + FIELD_U.y) * 0.5
	var cz := (FIELD_Z.x + FIELD_Z.y) * 0.5
	var length := FIELD_U.y - FIELD_U.x
	var width := FIELD_Z.y - FIELD_Z.x
	_g.box(Vector3(length + 4.0, 0.03, width + 4.0), Transform3D(Basis.IDENTITY, Vector3(x0 - cu, 0.015, cz)), turf)
	for side in [-1.0, 1.0]:
		_g.box(Vector3(length, 0.04, 0.15), Transform3D(Basis.IDENTITY, Vector3(x0 - cu, 0.035, cz + side * width * 0.5)), lines)
		_g.box(Vector3(0.15, 0.04, width), Transform3D(Basis.IDENTITY, Vector3(x0 - cu + side * length * 0.5, 0.035, cz)), lines)
		# Áreas chicas y porterías
		var gx: float = x0 - cu + side * length * 0.5
		_g.box(Vector3(0.15, 0.04, 16.0), Transform3D(Basis.IDENTITY, Vector3(gx - side * 9.0, 0.035, cz)), lines)
		for e in [-8.0, 8.0]:
			_g.box(Vector3(9.0, 0.04, 0.15), Transform3D(Basis.IDENTITY, Vector3(gx - side * 4.5, 0.035, cz + e)), lines)
			_g.cyl(0.07, 0.07, 2.4, Transform3D(Basis.IDENTITY, Vector3(gx, 1.2, cz + e * 0.45)), lines, 6, true)
		_g.cyl(0.07, 0.07, 7.3, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(gx, 2.4, cz)), lines, 6)
	_g.box(Vector3(0.15, 0.04, width), Transform3D(Basis.IDENTITY, Vector3(x0 - cu, 0.035, cz)), lines)
	_g.torus(8.9, 9.1, Transform3D(Basis.from_scale(Vector3(1.0, 0.02, 1.0)), Vector3(x0 - cu, 0.035, cz)), lines, 32)


func _juegos(base: Vector3) -> void:
	var metal := _g.material(Color("d0452f"), 0.5, 0.5)
	var blue := _g.material(Color("2f78b7"), 0.5, 0.4)
	var sand := _g.material(Color("d9c89a"), 1.0)
	_g.box(Vector3(20.0, 0.05, 24.0), Transform3D(Basis.IDENTITY, base + Vector3(0, 0.025, 0)), sand)
	# Columpios
	for e in [-2.0, 2.0]:
		_g.box(Vector3(0.12, 3.0, 0.12), Transform3D(Basis(Vector3.FORWARD, 0.3), base + Vector3(-5.0 - 0.45, 1.45, -6.0 + e)), metal)
		_g.box(Vector3(0.12, 3.0, 0.12), Transform3D(Basis(Vector3.FORWARD, -0.3), base + Vector3(-5.0 + 0.45, 1.45, -6.0 + e)), metal)
	_g.box(Vector3(0.12, 0.12, 4.4), Transform3D(Basis.IDENTITY, base + Vector3(-5.0, 2.9, -6.0)), metal)
	for e in [-1.0, 1.0]:
		_g.box(Vector3(0.5, 0.06, 0.25), Transform3D(Basis.IDENTITY, base + Vector3(-5.0, 0.6, -6.0 + e)), blue)
		_g.box(Vector3(0.02, 2.3, 0.02), Transform3D(Basis.IDENTITY, base + Vector3(-5.0, 1.75, -6.0 + e - 0.11)), metal)
		_g.box(Vector3(0.02, 2.3, 0.02), Transform3D(Basis.IDENTITY, base + Vector3(-5.0, 1.75, -6.0 + e + 0.11)), metal)
	# Resbaladilla
	_g.box(Vector3(1.4, 2.2, 1.4), Transform3D(Basis.IDENTITY, base + Vector3(4.0, 1.1, 5.0)), blue, true)
	_g.box(Vector3(0.9, 0.08, 4.0), Transform3D(Basis(Vector3.RIGHT, -0.52), base + Vector3(4.0, 1.1, 7.55)), metal)
	_g.box(Vector3(0.9, 0.08, 2.6), Transform3D(Basis(Vector3.RIGHT, 1.0), base + Vector3(4.0, 1.1, 3.6)), metal)
	# Sube y baja
	_g.box(Vector3(0.3, 0.1, 4.0), Transform3D(Basis(Vector3.RIGHT, 0.18), base + Vector3(-4.0, 0.45, 6.0)), _g.material(Color("f0c43a"), 0.6))
	_g.box(Vector3(0.3, 0.4, 0.3), Transform3D(Basis.IDENTITY, base + Vector3(-4.0, 0.2, 6.0)), metal)


func _tree(base: Vector3, kind: int, size: float) -> void:
	var bark := _g.material(Color("5b4634"), 1.0)
	var palettes := [
		[Color("8a6bbf"), Color("9d7fd0")],
		[Color("3f6a34"), Color("355b2c")],
		[Color("5a7f3a"), Color("6c9046")],
	]
	var leaves: Array = palettes[kind]
	var trunk := 2.4 if kind != 2 else 3.2
	_g.cyl(0.18 * size, 0.3 * size, trunk * size, Transform3D(Basis.IDENTITY, base + Vector3(0, trunk * size * 0.5, 0)), bark, 6)
	_g.collider_box(Vector3(0.5, 3.0, 0.5) * size, Transform3D(Basis.IDENTITY, base + Vector3(0, 1.5 * size, 0)))
	var top := base + Vector3(0, trunk * size, 0)
	if kind == 0:
		# Jacaranda: copa ancha y aplanada
		_g.sphere(3.0 * size, Transform3D(Basis.from_scale(Vector3(1.0, 0.55, 1.0)), top + Vector3(0, 1.4 * size, 0)), _g.material(leaves[0], 1.0), 9)
		_g.sphere(1.9 * size, Transform3D(Basis.from_scale(Vector3(1.0, 0.6, 1.0)), top + Vector3(1.2 * size, 2.0 * size, 0.4 * size)), _g.material(leaves[1], 1.0), 8)
	else:
		_g.sphere(2.3 * size, Transform3D(Basis.from_scale(Vector3(1.0, 1.1 if kind == 2 else 0.85, 1.0)), top + Vector3(0, 1.6 * size, 0)), _g.material(leaves[0], 1.0), 9)
		_g.sphere(1.5 * size, Transform3D(Basis.IDENTITY, top + Vector3(-0.9 * size, 2.4 * size, 0.7 * size)), _g.material(leaves[1], 1.0), 8)


func _bench(where: Transform3D) -> void:
	var iron := _g.material(Color("2c3a33"), 0.6, 0.5)
	var wood := _g.material(Color("8a5a35"), 0.8)
	for side in [-0.75, 0.75]:
		_g.box(Vector3(0.08, 0.45, 0.5), where * Transform3D(Basis.IDENTITY, Vector3(side, 0.225, 0.0)), iron)
		_g.box(Vector3(0.08, 0.5, 0.06), where * Transform3D(Basis.IDENTITY, Vector3(side, 0.7, 0.24)), iron)
	for k in range(3):
		_g.box(Vector3(1.7, 0.04, 0.12), where * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.47, -0.16 + k * 0.15)), wood)
	for k in range(2):
		_g.box(Vector3(1.7, 0.1, 0.04), where * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.66 + k * 0.2, 0.26)), wood)
	_g.collider_box(Vector3(1.7, 0.9, 0.6), where * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.45, 0.0)))


func _lamp(base: Vector3) -> void:
	var iron := _g.material(Color("1f2826"), 0.55, 0.6)
	var glass := _g.material(Color("fff1c4"), 0.3, 0.0, 1.6)
	_g.cyl(0.07, 0.11, 3.8, Transform3D(Basis.IDENTITY, base + Vector3(0, 1.9, 0)), iron, 6, true)
	_g.cyl(0.18, 0.12, 0.45, Transform3D(Basis.IDENTITY, base + Vector3(0, 4.0, 0)), glass, 6)
	_g.cyl(0.24, 0.24, 0.06, Transform3D(Basis.IDENTITY, base + Vector3(0, 4.26, 0)), iron, 6)


# ---------------------------------------------------------------- cerro

func _hill_details() -> void:
	# Matorral y huizaches salpicados en las laderas, lejos del camino
	var shrub_a := _g.material(Color("5d6e3a"), 1.0)
	var shrub_b := _g.material(Color("6f7b43"), 1.0)
	var bark := _g.material(Color("4e3f30"), 1.0)
	var rock := _g.material(Color("8a8174"), 1.0)
	var placed := 0
	var tries := 0
	while placed < 170 and tries < 3000:
		tries += 1
		var u := _rng.randf_range(PARK_U + 14.0, DEPTH - 12.0)
		var z := _rng.randf_range(-HALF_Z + 12.0, HALF_Z - 12.0)
		var x := -border - u
		if _road_info(x, z).x < 9.0:
			continue
		var dx := x - _cx
		if sqrt(dx * dx + z * z) < PLATEAU + 4.0:
			continue
		var h := height_at(x, z)
		var base := Vector3(x, h, z)
		var roll := _rng.randf()
		if roll < 0.25:
			var s := _rng.randf_range(0.6, 1.6)
			_g.sphere(s, Transform3D(Basis.from_scale(Vector3(1.2, 0.7, 1.0)), base + Vector3(0, s * 0.2, 0)), rock, 6)
		elif roll < 0.6:
			var s := _rng.randf_range(0.8, 1.4)
			_g.cyl(0.12 * s, 0.2 * s, 1.8 * s, Transform3D(Basis.IDENTITY, base + Vector3(0, 0.9 * s, 0)), bark, 5)
			_g.sphere(1.9 * s, Transform3D(Basis.from_scale(Vector3(1.0, 0.45, 1.0)), base + Vector3(0, 2.0 * s, 0)), shrub_a, 7)
			_g.collider_box(Vector3(0.4, 2.0, 0.4) * s, Transform3D(Basis.IDENTITY, base + Vector3(0, s, 0)))
		else:
			var s := _rng.randf_range(0.6, 1.3)
			_g.sphere(s, Transform3D(Basis.from_scale(Vector3(1.3, 0.8, 1.1)), base + Vector3(0, s * 0.4, 0)), shrub_b, 6)
		placed += 1


func _mirador() -> void:
	var top := Vector3(_cx, HILL_H, 0.0)
	var floor_mat := _g.material(Color("c9b896"), 0.95)
	var stone := _g.material(Color("a99a7d"), 0.95)
	var white := _g.material(Color("f2efe6"), 0.8)
	var iron := _g.material(Color("2a2f2f"), 0.5, 0.6)
	_g.cyl(14.5, 15.0, 0.6, Transform3D(Basis.IDENTITY, top + Vector3(0, -0.2, 0)), floor_mat, 32)
	# Barandal de piedra con hueco donde llega el camino
	var gap := fposmod(_spiral_theta_total(), TAU)
	for k in range(48):
		var a := TAU * float(k) / 48.0
		if absf(angle_difference(a, gap)) < 0.42:
			continue
		var p := top + Vector3(cos(a) * 14.0, 0.0, sin(a) * 14.0)
		_g.box(Vector3(0.45, 1.0, 1.9), Transform3D(Basis(Vector3.UP, -a), p + Vector3(0, 0.6, 0)), stone, true)
		_g.box(Vector3(0.6, 0.12, 1.95), Transform3D(Basis(Vector3.UP, -a), p + Vector3(0, 1.15, 0)), floor_mat)
	# La cruz del cerro, blanca, sobre su base
	var cross_at := top + Vector3(-5.0, 0.0, 0.0)
	_g.box(Vector3(3.0, 1.2, 3.0), Transform3D(Basis.IDENTITY, cross_at + Vector3(0, 0.6, 0)), stone, true)
	_g.box(Vector3(0.9, 14.0, 0.9), Transform3D(Basis.IDENTITY, cross_at + Vector3(0, 8.2, 0)), white, true)
	_g.box(Vector3(0.9, 0.9, 6.5), Transform3D(Basis.IDENTITY, cross_at + Vector3(0, 11.5, 0)), white)
	# Bancas mirando a la ciudad y unos binoculares de moneda
	for z in [-6.0, -2.0, 2.0, 6.0]:
		_bench(Transform3D(Basis(Vector3.UP, PI * 0.5), top + Vector3(9.5, 0.1, z)))
	for z in [-3.8, 3.8]:
		var b := top + Vector3(12.2, 0.1, z)
		_g.cyl(0.09, 0.12, 1.1, Transform3D(Basis.IDENTITY, b + Vector3(0, 0.55, 0)), iron, 6, true)
		_g.box(Vector3(0.5, 0.3, 0.35), Transform3D(Basis(Vector3.FORWARD, 0.25), b + Vector3(0, 1.25, 0)), _g.material(Color("2f6f8a"), 0.5, 0.4))
	_lamp(top + Vector3(4.0, 0.1, 10.0))
	_lamp(top + Vector3(4.0, 0.1, -10.0))


func _backdrop() -> void:
	# Sierra lejana detrás del cerro, solo para la vista
	var far_a := _g.material(Color("52624f"), 1.0)
	var far_b := _g.material(Color("5f6e58"), 1.0)
	var z := -HALF_Z - 40.0
	var k := 0
	while z < HALF_Z + 60.0:
		var s := 46.0 + float(k % 3) * 12.0
		_g.dome(s, s * (0.75 + float(k % 2) * 0.25), Transform3D(Basis.IDENTITY, Vector3(-border - DEPTH - 35.0 - float(k % 2) * 30.0, -4.0, z)), far_a if k % 2 == 0 else far_b, 7)
		z += 52.0
		k += 1


func _letters() -> void:
	# Letras grandes pintadas en la ladera que ve a la ciudad
	var text := "PUERTO COBRE"
	var spacing := 6.0
	var r_line := 66.0
	for k in text.length():
		var ch := text[k]
		if ch == " ":
			continue
		var z := (float(text.length() - 1) * 0.5 - float(k)) * spacing
		var x := _cx + r_line
		var h := height_at(x, z)
		var e := 1.0
		var n := Vector3(height_at(x - e, z) - height_at(x + e, z), 2.0 * e, height_at(x, z - e) - height_at(x, z + e)).normalized()
		var where := Transform3D(Basis.looking_at(-n, Vector3.UP), Vector3(x, h + 0.2, z) + n * 0.1)
		_g.text(ch, 9.0, 0.15, where, _g.material(Color("f4f1e8"), 0.9))
