class_name CityTerrain
extends RefCounted

## Mallas y colisiones que siguen la altura de CityGrid.ground_y:
## el suelo, las calles, las banquetas, el pasto de las plazas y el muro del borde

## Altura compartida por el asfalto y la colisión sobre la cota de CityGrid.
const JuntaLejos := preload("res://scripts/junta_lejos.gd")
const COLLISION_LIFT := 0.04
const COLLISION_CELL := 2.0
## Distancia al centro del sector (104 m por lado) a la que el suelo pasa a celdas de 4 m
const SUELO_LEJOS := 150.0


static func normal_at(x: float, z: float) -> Vector3:
	var e := 0.5
	var dx := CityGrid.ground_y(x + e, z) - CityGrid.ground_y(x - e, z)
	var dz := CityGrid.ground_y(x, z + e) - CityGrid.ground_y(x, z - e)
	return Vector3(-dx / (2.0 * e), 1.0, -dz / (2.0 * e)).normalized()


## Rectángulo que sigue el terreno, elevado `lift` metros. `cells` es el tamaño de celda deseado
static func patch(st: SurfaceTool, center: Vector2, half: Vector2, lift: float, cell: float) -> void:
	var columns := maxi(1, ceili(half.x * 2.0 / cell))
	var rows := maxi(1, ceili(half.y * 2.0 / cell))
	var start := center - half
	var step := Vector2(half.x * 2.0 / columns, half.y * 2.0 / rows)
	var points: Array[Vector3] = []
	var normals: Array[Vector3] = []
	for row in rows + 1:
		for column in columns + 1:
			var x := start.x + column * step.x
			var z := start.y + row * step.y
			points.append(Vector3(x, CityGrid.ground_y(x, z) + lift, z))
			normals.append(normal_at(x, z))
	var width := columns + 1
	for row in rows:
		for column in columns:
			var a := row * width + column
			var b := a + 1
			var c := a + width + 1
			var d := a + width
			for index: int in [a, b, c, a, c, d]:
				st.set_normal(normals[index])
				st.set_uv2(Vector2.ZERO)
				st.add_vertex(points[index])


## Cara de cuatro puntos con la normal hacia `facing`
static func quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, facing: Vector3, uv2 := Vector2.ZERO) -> void:
	var normal := (c - a).cross(b - a)
	var order: Array[Vector3] = [a, b, c, a, c, d]
	if normal.dot(facing) < 0.0:
		order = [a, c, b, a, d, c]
		normal = -normal
	st.set_normal(normal.normalized())
	st.set_uv2(uv2)
	for point in order:
		st.add_vertex(point)


## Losa de banqueta de una manzana: la cara de arriba sigue el terreno y el borde
## inclinado baja hasta la calle. El borde lleva UV2.x = 1 para pintarlo de amarillo
static func sidewalk(center: Vector2, half: float, top: float, curb: float, cell: float) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	patch(st, center, Vector2(half, half), top, cell)
	var segments := maxi(1, ceili(half * 2.0 / cell))
	var corners: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for side in 4:
		var from := corners[side]
		var to := corners[(side + 1) % 4]
		var outward := Vector3(from.x + to.x, 0.0, from.y + to.y) * 0.5
		for segment in segments:
			var p0 := center + from.lerp(to, float(segment) / segments) * half
			var p1 := center + from.lerp(to, float(segment + 1) / segments) * half
			var q0 := center + from.lerp(to, float(segment) / segments) * (half + curb)
			var q1 := center + from.lerp(to, float(segment + 1) / segments) * (half + curb)
			quad(st,
				Vector3(p0.x, CityGrid.ground_y(p0.x, p0.y) + top, p0.y),
				Vector3(p1.x, CityGrid.ground_y(p1.x, p1.y) + top, p1.y),
				Vector3(q1.x, CityGrid.ground_y(q1.x, q1.y) + 0.015, q1.y),
				Vector3(q0.x, CityGrid.ground_y(q0.x, q0.y) + 0.015, q0.y),
				outward + Vector3.UP, Vector2(1.0, 0.0))
	st.index()
	return st.commit()


## Una sola cuadrícula alimenta tanto a Jolt como a las mallas visibles.
## Cada sector se descarta por separado y los cruces comparten vértices.
static func build_ground(parent: Node3D, half: float, asphalt: Material, sand: Material, edge: Array[Material] = []) -> void:
	var count := ceili(half / COLLISION_CELL) * 2 + 1
	var origin := -float(count - 1) * 0.5 * COLLISION_CELL
	var heights := PackedFloat32Array()
	heights.resize(count * count)
	for row in count:
		for column in count:
			var x := origin + column * COLLISION_CELL
			var z := origin + row * COLLISION_CELL
			# La escala uniforme de la forma multiplica también las alturas
			heights[row * count + column] = (CityGrid.ground_y(x, z) + COLLISION_LIFT) / COLLISION_CELL
	var shape := HeightMapShape3D.new()
	shape.map_width = count
	shape.map_depth = count
	shape.map_data = heights
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.scale = Vector3.ONE * COLLISION_CELL
	var body := StaticBody3D.new()
	body.add_child(collider)
	parent.add_child(body)
	var sector := roundi(CityGrid.PITCH * 2.0 / COLLISION_CELL)
	var limit := CityGrid.half_extent()
	# La misma máscara para X y Z. Cada entrada describe el centro de una celda.
	var street := PackedByteArray()
	street.resize(count - 1)
	for i in count - 1:
		var at := origin + (i + 0.5) * COLLISION_CELL
		var nearest := clampf(roundf(at / CityGrid.PITCH) * CityGrid.PITCH, -limit, limit)
		street[i] = 1 if absf(at - nearest) <= CityGrid.ASPHALT_HALF else 0
	var lejanos: Array[MeshInstance3D] = []
	for row in range(0, count - 1, sector):
		for col in range(0, count - 1, sector):
			var cells := Vector2i(mini(sector, count - 1 - col), mini(sector, count - 1 - row))
			# De lejos basta una celda de cada cuatro: el color de la calle va por vértice y aguanta
			for step: int in [1, 2]:
				if step == 2 and (cells.x % 2 != 0 or cells.y % 2 != 0):
					break
				var mesh := _sector(heights, count, origin, Vector2i(col, row), cells, street, limit, asphalt, sand, edge, step)
				var tile := MeshInstance3D.new()
				tile.mesh = mesh
				tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if cells.x % 2 == 0 and cells.y % 2 == 0:
					tile.visibility_range_end = SUELO_LEJOS if step == 1 else 0.0
					tile.visibility_range_begin = SUELO_LEJOS if step == 2 else 0.0
				parent.add_child(tile)
				if tile.visibility_range_end == 0.0:
					lejanos.append(tile)
	JuntaLejos.suelos(parent, lejanos, 420.0, 480.0)


static func _sector(heights: PackedFloat32Array, count: int, origin: float, start: Vector2i,
		cells: Vector2i, street: PackedByteArray, limit: float, asphalt: Material, sand: Material, edge: Array[Material], step := 1) -> ArrayMesh:
	cells = cells / step
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var road_data := PackedVector2Array()
	var concrete := PackedVector2Array()
	var road_indices := PackedInt32Array()
	var sand_indices := PackedInt32Array()
	var costa := Costa.activa()
	# Pasto, andador y concreto de la franja del borde, en el orden de Costa.Suelo
	var edge_indices: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array(), PackedInt32Array(), PackedInt32Array()]
	var width := cells.x + 1
	for row in cells.y + 1:
		var rz := start.y + row * step
		var z := origin + rz * COLLISION_CELL
		for col in width:
			var cx := start.x + col * step
			var x := origin + cx * COLLISION_CELL
			var i := rz * count + cx
			var dx := heights[i + 1] - heights[i - 1] if cx > 0 and cx < count - 1 else 0.0
			var dz := heights[i + count] - heights[i - count] if rz > 0 and rz < count - 1 else 0.0
			vertices.append(Vector3(x, heights[i] * COLLISION_CELL, z))
			normals.append(Vector3(-dx, 2.0, -dz).normalized())
			var at := Vector2(x, z)
			var area := StreetPlan.zone(at, -0.1)
			# Los taludes del dren son de concreto: la máscara va en UV y no cambia el barrio
			# Y la profundidad en metros en UV.y, para manchar el fondo y la marca del agua
			var hondo := StreetLayouts.dren_depth(at) if area == StreetPlan.FABRIL else 0.0
			concrete.append(Vector2(clampf(hondo / 1.5, 0.0, 1.0), hondo))
			if area != StreetPlan.GRID:
				road_data.append(Vector2(StreetPlan.street_distance(at), float(area)))
			else:
				road_data.append(Vector2(COLLISION_CELL, 0.0))
			if row == cells.y or col == cells.x:
				continue
			var road := street[cx] != 0 or street[rz] != 0 or street[cx + step - 1] != 0 or street[rz + step - 1] != 0 or area != StreetPlan.GRID
			var kind := -1
			var mx := x + COLLISION_CELL * step * 0.5
			var mz := z + COLLISION_CELL * step * 0.5
			if costa and Costa.franja(mx, mz):
				road = Costa.calle(mx, mz)
				kind = Costa.suelo(mx, mz)
			# La losa de la banqueta ya cubre el interior de cada manzana.
			if not road and x >= -limit and x < limit and z >= -limit and z < limit:
				continue
			var indices := road_indices if road else sand_indices
			var a := row * width + col
			if kind >= 0 and not road:
				edge_indices[kind].append_array([a, a + 1, a + width, a + 1, a + width + 1, a + width])
				continue
			# Misma diagonal que el HeightMapShape3D de Jolt: si no, en laderas
			# empinadas lo que se ve y lo que se pisa difieren medio metro.
			indices.append(a)
			indices.append(a + 1)
			indices.append(a + width)
			indices.append(a + 1)
			indices.append(a + width + 1)
			indices.append(a + width)
	var mesh := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV2] = road_data
	arrays[Mesh.ARRAY_TEX_UV] = concrete
	for road in [true, false]:
		var indices := road_indices if road else sand_indices
		if indices.is_empty():
			continue
		arrays[Mesh.ARRAY_INDEX] = indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, asphalt if road else sand)
	for kind in edge_indices.size():
		if edge_indices[kind].is_empty():
			continue
		arrays[Mesh.ARRAY_INDEX] = edge_indices[kind]
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, edge[kind])
	return mesh


## Muro bajo que sigue el terreno entre dos puntos
static func wall(st: SurfaceTool, from: Vector2, to: Vector2, thickness: float, height: float, cell: float) -> void:
	var length := from.distance_to(to)
	var along := (to - from) / length
	var across := Vector2(-along.y, along.x) * thickness * 0.5
	var segments := maxi(1, ceili(length / cell))
	for segment in segments:
		var a := from + along * length * float(segment) / segments
		var b := from + along * length * float(segment + 1) / segments
		var base_a := CityGrid.ground_y(a.x, a.y) - 0.3
		var base_b := CityGrid.ground_y(b.x, b.y) - 0.3
		var top_a := CityGrid.ground_y(a.x, a.y) + height
		var top_b := CityGrid.ground_y(b.x, b.y) + height
		for side: float in [-1.0, 1.0]:
			var oa := a + across * side
			var ob := b + across * side
			quad(st, Vector3(oa.x, base_a, oa.y), Vector3(ob.x, base_b, ob.y), Vector3(ob.x, top_b, ob.y), Vector3(oa.x, top_a, oa.y), Vector3(across.x * side, 0.0, across.y * side))
		var la := a - across
		var ra := a + across
		var lb := b - across
		var rb := b + across
		quad(st, Vector3(la.x, top_a, la.y), Vector3(ra.x, top_a, ra.y), Vector3(rb.x, top_b, rb.y), Vector3(lb.x, top_b, lb.y), Vector3.UP)
