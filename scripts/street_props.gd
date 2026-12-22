extends Node3D

# Mobiliario de banqueta: botes, bancas, hidrantes, jardineras, expendedores y paradas.
# Cada tipo es una sola malla con colores por vértice y se dibuja en un lote por manzana.
# Los coches los tumban al pasar y las explosiones los avientan.

const LAMP_SPACING: Array[float] = [-13.0, 1.0]
const PALM_OFFSET := 18.05
const ROW := 17.95
const FREE_AROUND := 1.9
const SLOTS: Array[float] = [-10.6, -7.6, -4.4, 4.2, 7.4, 10.6, 13.2]
const DRAW_RANGE := 72.0
# Inicio del jugador y subfusil de arranque: la banqueta queda libre para subir al coche
const KEEP_CLEAR: Array[Vector3] = [Vector3(8.7, 0.0, 18.9), Vector3(10.6, 0.0, 14.3)]

var _meshes := {}
var _shapes := {}
var _material := StandardMaterial3D.new()
var _by_sector := {}


func build(centers: Array[Vector2]) -> void:
	if not Ajustes.valor("mapa", "mobiliario_calles"):
		return
	_material.vertex_color_use_as_albedo = true
	_material.roughness = 0.82
	_material.metallic_specular = 0.3
	_build_meshes()
	var rng := RandomNumberGenerator.new()
	rng.seed = Ajustes.entero("mapa", "semilla") + 313
	var shelters := 0
	for center in centers:
		var placements := {}
		var has_hydrant := false
		var sides: Array[Vector2] = [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]
		var shelter_side := -1
		if rng.randf() < 0.22 and not CityGrid.is_park(center):
			shelter_side = rng.randi() % 4
		for side_index in sides.size():
			var outward := sides[side_index]
			var blocked := _blocked_along(center, outward)
			if side_index == shelter_side:
				_place(placements, "parada", center, outward, -6.0)
				blocked.append_array([-7.6, -4.4, -6.0])
				shelters += 1
			for along in SLOTS:
				if _too_close(along, blocked) or rng.randf() < 0.58:
					continue
				var kind := _pick_kind(rng, has_hydrant)
				has_hydrant = has_hydrant or kind == "hidrante"
				_place(placements, kind, center, outward, along)
				blocked.append(along)
		_emit(center, placements)
	_meshes.clear()
	if Eventos.has_signal("explosion"):
		Eventos.explosion.connect(_on_explosion)


func _blocked_along(center: Vector2, outward: Vector2) -> Array[float]:
	var blocked: Array[float] = []
	# Faroles: mismo reparto que street_furniture.gd
	for along in LAMP_SPACING:
		if outward.y != 0.0 or signf(center.x) == outward.x or along > 0.0:
			blocked.append(along)
	# Palmeras de la orilla interior
	if outward.x != 0.0 and outward.x == -signf(center.x):
		var flip := 1.0 if center.y > 0.0 else -1.0
		blocked.append_array([-15.2 * flip, 7.0 * flip])
	return blocked


func _too_close(along: float, blocked: Array[float]) -> bool:
	for other in blocked:
		if absf(other - along) < FREE_AROUND:
			return true
	return false


func _pick_kind(rng: RandomNumberGenerator, has_hydrant: bool) -> String:
	var roll := rng.randf()
	if roll < 0.14 and not has_hydrant:
		return "hidrante"
	if roll < 0.46:
		return "bote"
	if roll < 0.68:
		return "banca"
	if roll < 0.88:
		return "jardinera"
	return "expendedor"


func _place(placements: Dictionary, kind: String, center: Vector2, outward: Vector2, along: float) -> void:
	var normal := Vector3(outward.x, 0.0, outward.y)
	var tangent := Vector3.UP.cross(normal)
	var spot := CityGrid.lift(Vector3(center.x, CityGrid.SIDEWALK_Y, center.y) + normal * ROW + tangent * along)
	# En una banqueta en pendiente la pieza se asienta en la orilla más baja: la parada mide
	# 3.6 m y con el punto de en medio un extremo quedaba en el aire
	var reach := 1.8 if kind == "parada" else 0.5
	var floor_y := spot.y
	for t: float in [-reach, reach]:
		for n: float in [-0.7, 0.7]:
			var q := spot + tangent * t + normal * n
			floor_y = minf(floor_y, CityGrid.lift(Vector3(q.x, CityGrid.SIDEWALK_Y, q.z)).y)
	spot.y = floor_y
	# Eje local +Z hacia la calle
	var basis := Basis(tangent, Vector3.UP, normal)
	for clear in KEEP_CLEAR:
		if Vector2(spot.x - clear.x, spot.z - clear.z).length() < 8.0:
			return
	if not placements.has(kind):
		placements[kind] = []
	placements[kind].append(Transform3D(basis, spot))


func _emit(center: Vector2, placements: Dictionary) -> void:
	var sector: Array = []
	for kind: String in placements:
		var list: Array = placements[kind]
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = _meshes[kind]
		multimesh.instance_count = list.size()
		var holder := MultiMeshInstance3D.new()
		holder.multimesh = multimesh
		# La jardinera trae un material por superficie: maceta y arbustos
		holder.material_override = null if kind == "jardinera" else _material
		holder.visibility_range_end = DRAW_RANGE
		holder.visibility_range_end_margin = 6.0
		holder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(holder)
		for index in list.size():
			var placement: Transform3D = list[index]
			multimesh.set_instance_transform(index, placement)
			var body := Prop.new()
			body.kind = kind
			body.index = index
			body.multimesh = multimesh
			body.base = placement
			body.transform = placement
			if kind != "parada":
				body.add_to_group("breakable_props")
			add_child(body)
			for shape: Array in _shapes[kind]:
				var collider := CollisionShape3D.new()
				collider.shape = shape[0]
				collider.position = shape[1]
				body.add_child(collider)
			if kind == "parada":
				_shelter_sign(placement)
			else:
				sector.append(body)
	_by_sector[center] = sector


func _shelter_sign(placement: Transform3D) -> void:
	var sign := Label3D.new()
	sign.text = "PARADA"
	sign.font = preload("res://assets/fonts/barlow-condensed.ttf")
	sign.font_size = 40
	sign.pixel_size = 0.0055
	sign.modulate = Color("f4ead6")
	sign.outline_size = 0
	sign.double_sided = false
	sign.visibility_range_end = DRAW_RANGE
	sign.transform = placement * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.42, 0.72))
	add_child(sign)


func _on_explosion(at: Vector3) -> void:
	for key: Vector2 in _by_sector:
		if key.distance_to(Vector2(at.x, at.z)) > CityGrid.PITCH * 0.9:
			continue
		# Sin tipo en el bucle: un poste ya liberado no se puede asignar a una variable Prop
		for item in _by_sector[key]:
			if not is_instance_valid(item):
				continue
			var body := item as Prop
			if body.knocked:
				continue
			var away := body.global_position - at
			away.y = 0.0
			if away.length() < 7.5:
				body.knock(away.normalized() if away.length() > 0.05 else Vector3.FORWARD, 14.0 - away.length())


# Mallas -----------------------------------------------------------------

func _build_meshes() -> void:
	var dark_green := Color("2c463a")
	var copper := Color("b26a3e")
	var metal := Color("2d3234")
	var wood := Color("8d5c36")
	var concrete := Color("c7bca6")

	var st := _begin()
	_cylinder(st, 0.26, 0.28, 0.82, Vector3.ZERO, dark_green)
	_cylinder(st, 0.285, 0.285, 0.07, Vector3(0, 0.52, 0), copper)
	_cylinder(st, 0.3, 0.3, 0.06, Vector3(0, 0.82, 0), copper)
	_cylinder(st, 0.24, 0.1, 0.09, Vector3(0, 0.88, 0), dark_green)
	_meshes["bote"] = st.commit()
	_shapes["bote"] = [[_cyl_shape(0.3, 0.97), Vector3(0, 0.485, 0)]]

	st = _begin()
	_cylinder(st, 0.17, 0.17, 0.07, Vector3.ZERO, Color("8a2a22"))
	_cylinder(st, 0.12, 0.12, 0.5, Vector3(0, 0.07, 0), Color("bf3328"))
	_cylinder(st, 0.15, 0.15, 0.05, Vector3(0, 0.55, 0), Color("bf3328"))
	_cylinder(st, 0.13, 0.05, 0.13, Vector3(0, 0.6, 0), Color("d9b23c"))
	_box(st, Vector3(0.36, 0.09, 0.09), Vector3(0, 0.41, 0), Color("d9b23c"))
	_box(st, Vector3(0.09, 0.11, 0.2), Vector3(0, 0.33, 0.09), Color("d9b23c"))
	_meshes["hidrante"] = st.commit()
	_shapes["hidrante"] = [[_cyl_shape(0.17, 0.75), Vector3(0, 0.375, 0)]]

	st = _begin()
	for z: float in [-0.13, 0.0, 0.13]:
		_box(st, Vector3(1.7, 0.045, 0.11), Vector3(0, 0.44, z), wood)
	for y: float in [0.6, 0.75]:
		_box(st, Vector3(1.7, 0.1, 0.04), Vector3(0, y, -0.22), wood)
	for x: float in [-0.7, 0.7]:
		_box(st, Vector3(0.06, 0.42, 0.06), Vector3(x, 0.21, 0.12), metal)
		_box(st, Vector3(0.06, 0.82, 0.06), Vector3(x, 0.41, -0.2), metal)
		_box(st, Vector3(0.06, 0.05, 0.42), Vector3(x, 0.4, -0.04), metal)
	_meshes["banca"] = st.commit()
	_shapes["banca"] = [[_box_shape(Vector3(1.78, 0.86, 0.5)), Vector3(0, 0.43, -0.03)]]

	st = _begin()
	_box(st, Vector3(1.15, 0.5, 0.58), Vector3(0, 0.25, 0), concrete)
	_box(st, Vector3(1.05, 0.03, 0.48), Vector3(0, 0.5, 0), Color("4a3a2c"))
	_meshes["jardinera"] = _with_bushes(st.commit())
	_shapes["jardinera"] = [[_box_shape(Vector3(1.15, 0.6, 0.58)), Vector3(0, 0.3, 0)]]

	st = _begin()
	_box(st, Vector3(0.48, 0.06, 0.42), Vector3(0, 0.03, 0), metal)
	_box(st, Vector3(0.44, 0.78, 0.38), Vector3(0, 0.45, 0), Color("27598a"))
	_box(st, Vector3(0.36, 0.3, 0.02), Vector3(0, 0.62, 0.195), Color("dfe5e2"))
	_box(st, Vector3(0.48, 0.05, 0.42), Vector3(0, 0.86, 0), Color("1d4366"))
	_meshes["expendedor"] = st.commit()
	_shapes["expendedor"] = [[_box_shape(Vector3(0.48, 0.9, 0.42)), Vector3(0, 0.45, 0)]]

	st = _begin()
	for x: float in [-1.6, 1.6]:
		for z: float in [-0.45, 0.45]:
			_box(st, Vector3(0.07, 2.38, 0.07), Vector3(x, 1.19, z), metal)
	_box(st, Vector3(3.6, 0.09, 1.34), Vector3(0, 2.42, 0.02), Color("1e566b"))
	_box(st, Vector3(3.64, 0.14, 0.05), Vector3(0, 2.42, 0.69), copper)
	_box(st, Vector3(0.06, 1.7, 0.86), Vector3(1.64, 1.15, 0), metal)
	_box(st, Vector3(0.07, 1.5, 0.72), Vector3(1.64, 1.17, 0), Color("ece0c3"))
	_box(st, Vector3(2.4, 0.06, 0.38), Vector3(-0.1, 0.46, -0.18), wood)
	for x: float in [-1.1, 0.9]:
		_box(st, Vector3(0.06, 0.44, 0.3), Vector3(x, 0.22, -0.18), metal)
	_meshes["parada"] = st.commit()
	_shapes["parada"] = [
		[_box_shape(Vector3(2.4, 0.5, 0.38)), Vector3(-0.1, 0.25, -0.18)],
		[_box_shape(Vector3(0.12, 1.7, 0.86)), Vector3(1.64, 1.15, 0)],
	]


## La jardinera lleva dos arbustos de Quaternius con hojas con textura. La maceta
## conserva el material de color de vértice en su propia superficie.
func _with_bushes(planter: ArrayMesh) -> ArrayMesh:
	planter.surface_set_material(0, _material)
	var bush := KitCatalog.mesh("arbusto_chico")
	if bush == null:
		return planter
	var spots := [
		Transform3D(Basis.from_scale(Vector3(0.62, 0.6, 0.58)), Vector3(-0.24, 0.48, 0.0)),
		Transform3D(Basis(Vector3.UP, 1.3).scaled(Vector3(0.56, 0.66, 0.52)), Vector3(0.26, 0.48, 0.02)),
	]
	for spot: Transform3D in spots:
		var normal_basis := spot.basis.inverse().transposed()
		for surface in bush.get_surface_count():
			var arrays := bush.surface_get_arrays(surface)
			var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for i in vertices.size():
				vertices[i] = spot * vertices[i]
				normals[i] = (normal_basis * normals[i]).normalized()
			arrays[Mesh.ARRAY_VERTEX] = vertices
			arrays[Mesh.ARRAY_NORMAL] = normals
			arrays[Mesh.ARRAY_TANGENT] = null
			planter.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			planter.surface_set_material(planter.get_surface_count() - 1, bush.surface_get_material(surface))
	return planter


func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	var normal := (c - a).cross(b - a).normalized()
	st.set_color(GeoBatch.tono_de(color))
	st.set_normal(normal)
	for vertex: Vector3 in [a, b, c, a, c, d]:
		st.add_vertex(vertex)


func _box(st: SurfaceTool, size: Vector3, center: Vector3, color: Color) -> void:
	var h := size * 0.5
	var p := func(x: float, y: float, z: float) -> Vector3: return center + Vector3(x * h.x, y * h.y, z * h.z)
	_quad(st, p.call(-1, 1, -1), p.call(1, 1, -1), p.call(1, 1, 1), p.call(-1, 1, 1), color)
	_quad(st, p.call(-1, -1, 1), p.call(1, -1, 1), p.call(1, -1, -1), p.call(-1, -1, -1), color.darkened(0.3))
	_quad(st, p.call(-1, -1, 1), p.call(-1, 1, 1), p.call(1, 1, 1), p.call(1, -1, 1), color)
	_quad(st, p.call(1, -1, -1), p.call(1, 1, -1), p.call(-1, 1, -1), p.call(-1, -1, -1), color)
	_quad(st, p.call(1, -1, 1), p.call(1, 1, 1), p.call(1, 1, -1), p.call(1, -1, -1), color)
	_quad(st, p.call(-1, -1, -1), p.call(-1, 1, -1), p.call(-1, 1, 1), p.call(-1, -1, 1), color)


func _cylinder(st: SurfaceTool, bottom: float, top: float, height: float, base: Vector3, color: Color, segments: int = 10) -> void:
	var up := Vector3.UP * height
	for i in segments:
		var a0 := TAU * i / segments
		var a1 := TAU * (i + 1) / segments
		var d0 := Vector3(sin(a0), 0.0, cos(a0))
		var d1 := Vector3(sin(a1), 0.0, cos(a1))
		var slope := (bottom - top) / height
		st.set_color(GeoBatch.tono_de(color))
		var v := [base + d0 * bottom, base + d1 * bottom, base + up + d1 * top, base + up + d0 * top]
		var n := [(d0 + Vector3.UP * slope).normalized(), (d1 + Vector3.UP * slope).normalized()]
		for pair: Array in [[v[0], n[0]], [v[2], n[1]], [v[1], n[1]], [v[0], n[0]], [v[3], n[0]], [v[2], n[1]]]:
			st.set_normal(pair[1])
			st.add_vertex(pair[0])
		st.set_normal(Vector3.UP)
		for vertex: Vector3 in [base + up, v[2], v[3]]:
			st.add_vertex(vertex)


func _cyl_shape(radius: float, height: float) -> CylinderShape3D:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	return shape


func _box_shape(size: Vector3) -> BoxShape3D:
	var shape := BoxShape3D.new()
	shape.size = size
	return shape


class Prop extends StaticBody3D:
	const LIFT := {"bote": 0.29, "hidrante": 0.16, "banca": 0.05, "jardinera": 0.28, "expendedor": 0.21}
	const HEAVY := {"jardinera": 0.35, "banca": 0.6}
	var kind: String
	var index: int
	var multimesh: MultiMesh
	var base: Transform3D
	var knocked := false

	func knock(direction: Vector3, speed: float) -> void:
		if knocked:
			return
		knocked = true
		remove_from_group("breakable_props")
		set_deferred("collision_layer", 0)
		direction.y = 0.0
		direction = direction.normalized() if direction.length() > 0.01 else -base.basis.z
		var weight: float = HEAVY.get(kind, 1.0)
		var distance := clampf(speed * 0.2 * weight, 0.6, 5.5)
		var hop := clampf(speed * 0.04 * weight, 0.1, 0.9)
		var spin := randf_range(-0.8, 0.8)
		var tween := create_tween()
		tween.tween_method(_fly.bind(direction, distance, hop, spin), 0.0, 1.0, clampf(0.25 + distance * 0.09, 0.35, 0.75))
		if kind == "hidrante":
			_spray()
		tween.tween_interval(30.0)
		tween.tween_callback(_remove)

	func _fly(t: float, direction: Vector3, distance: float, hop: float, spin: float) -> void:
		var axis := Vector3.UP.cross(direction).normalized()
		var tip := Basis(axis, PI * 0.5 * smoothstep(0.0, 0.85, t)) * Basis(Vector3.UP, spin * t)
		var origin := base.origin + direction * distance * (1.0 - (1.0 - t) * (1.0 - t))
		origin.y += hop * 4.0 * t * (1.0 - t) + float(LIFT.get(kind, 0.1)) * smoothstep(0.0, 0.85, t)
		multimesh.set_instance_transform(index, Transform3D(tip * base.basis, origin))

	func _spray() -> void:
		var water := CPUParticles3D.new()
		water.amount = 70
		water.lifetime = 1.3
		water.direction = Vector3.UP
		water.spread = 9.0
		water.initial_velocity_min = 7.5
		water.initial_velocity_max = 9.5
		water.gravity = Vector3(0.0, -9.8, 0.0)
		water.scale_amount_min = 0.12
		water.scale_amount_max = 0.3
		water.color = Color(0.78, 0.89, 0.97, 0.7)
		var drop := SphereMesh.new()
		drop.radius = 0.5
		drop.height = 1.0
		drop.radial_segments = 6
		drop.rings = 3
		var wet := StandardMaterial3D.new()
		wet.vertex_color_use_as_albedo = true
		wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wet.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		drop.material = wet
		water.mesh = drop
		water.position = Vector3(0.0, 0.1, 0.0)
		water.visibility_range_end = 90.0
		add_child(water)
		var stop := get_tree().create_timer(14.0)
		stop.timeout.connect(func() -> void: water.emitting = false)

	func _remove() -> void:
		multimesh.set_instance_transform(index, Transform3D(Basis.IDENTITY, base.origin + Vector3.DOWN * 30.0))
		queue_free()
